use std::{num::NonZeroU8, sync::Arc};

use futures::{
    StreamExt,
    future::ready,
    stream::{self, BoxStream},
};
use hidpp::feature::{
    CreatableFeature, EmittingFeature,
    adjustable_dpi::AdjustableDpiFeature,
    change_host::ChangeHostFeature,
    hires_wheel::{HiResWheelEvent, HiResWheelFeature},
    reprog_controls::{CidReportingChange, ControlId, ReprogControlsEvent, ReprogControlsFeature},
    smartshift::{SmartShiftFeature, WheelMode as RatchetMode},
    thumbwheel::{ThumbwheelEvent, ThumbwheelFeature, ThumbwheelReportingMode},
    unified_battery::{BatteryEvent, BatteryInfo, BatteryStatus, UnifiedBatteryFeature},
    wireless_device_status::WirelessDeviceStatusFeature,
};
use unixlogic_core::{
    config::{ButtonConfig, Settings, WheelMode},
    edit::SMARTSHIFT_NEVER,
    model::Model,
    protocol::{Battery, Charge, DpiRange, Wheel},
    say,
};

use crate::{BoxError, MouseNode, Session};

const SENSOR: u8 = 0;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MouseEvent {
    /// Captured buttons held right now; 0 marks an empty slot.
    Buttons([u16; 4]),
    /// Movement while a captured button is held.
    Movement {
        dx: i16,
        dy: i16,
    },
    /// Thumb wheel rotation while it is captured.
    Rotation(i16),
    Battery(Battery),
    /// The main wheel switched between steps and free.
    WheelSwitched,
    /// The mouse restarted and may have forgotten its settings.
    Restarted,
    /// The mouse is gone; nothing else will follow.
    Lost,
}

/// Values found on the mouse before the first change to each of them. Kept by
/// the caller across reconnections, so that a stop puts them back.
#[derive(Debug, Default)]
pub struct Originals {
    dpi: Option<u16>,
    ratchet: Option<RatchetMode>,
    smartshift: Option<u8>,
    wheel_invert: Option<bool>,
    thumbwheel_invert: Option<bool>,
}

/// The value to write, if any: the configured one, or the original once the
/// configuration no longer asks for a change.
fn target<T: Copy + PartialEq>(wanted: Option<T>, original: &mut Option<T>, now: T) -> Option<T> {
    match wanted {
        Some(value) => {
            original.get_or_insert(now);
            Some(value)
        }
        None => original.take(),
    }
    .filter(|value| *value != now)
}

/// A connected mouse.
pub struct Mouse {
    pub model: &'static Model,
    session: Session,
    controls: Arc<ReprogControlsFeature>,
    battery: Option<Arc<UnifiedBatteryFeature>>,
    thumbwheel: Option<Arc<ThumbwheelFeature>>,
    wheel: Option<Arc<HiResWheelFeature>>,
}

impl Mouse {
    pub async fn open(node: &MouseNode) -> Result<Self, BoxError> {
        let session = Session::open(node).await?;
        Ok(Self {
            model: node.model,
            controls: session
                .feature()
                .ok_or("the mouse does not allow its buttons to be captured")?,
            battery: session.feature(),
            thumbwheel: session.feature(),
            wheel: session.feature(),
            session,
        })
    }

    /// Everything the mouse reports from now on. Events that arrive during a
    /// request wait in the stream.
    pub fn events(&self) -> BoxStream<'static, MouseEvent> {
        let mut sources = vec![
            self.session.lost.clone().map(|()| MouseEvent::Lost).boxed(),
            self.controls
                .listen()
                .filter_map(|event| {
                    ready(match event {
                        ReprogControlsEvent::DivertedButtons(cids) => {
                            Some(MouseEvent::Buttons(cids.map(|cid| cid.0)))
                        }
                        ReprogControlsEvent::DivertedRawMouseXy { dx, dy } => {
                            Some(MouseEvent::Movement { dx, dy })
                        }
                        _ => None,
                    })
                })
                .boxed(),
        ];
        if let Some(battery) = &self.battery {
            sources.push(
                battery
                    .listen()
                    .filter_map(|event| {
                        ready(match event {
                            BatteryEvent::InfoUpdate(info) => {
                                Some(MouseEvent::Battery(convert(info)))
                            }
                            _ => None,
                        })
                    })
                    .boxed(),
            );
        }
        if let Some(thumbwheel) = &self.thumbwheel {
            sources.push(
                thumbwheel
                    .listen()
                    .filter_map(|event| {
                        ready(match event {
                            ThumbwheelEvent::StatusUpdate(update) => {
                                Some(MouseEvent::Rotation(update.rotation))
                            }
                            _ => None,
                        })
                    })
                    .boxed(),
            );
        }
        if let Some(wheel) = &self.wheel {
            sources.push(
                wheel
                    .listen()
                    .filter_map(|event| {
                        ready(match event {
                            HiResWheelEvent::RatchetSwitch(_) => Some(MouseEvent::WheelSwitched),
                            _ => None,
                        })
                    })
                    .boxed(),
            );
        }
        if let Some(status) = self.session.feature::<WirelessDeviceStatusFeature>() {
            // The feature stops reporting when dropped, so the stream owns it.
            let events = status.listen();
            sources.push(
                events
                    .map(move |_| {
                        let _keep = &status;
                        MouseEvent::Restarted
                    })
                    .boxed(),
            );
        }
        stream::select_all(sources).boxed()
    }

    pub async fn battery(&self) -> Result<Option<Battery>, BoxError> {
        match &self.battery {
            Some(battery) => Ok(Some(convert(battery.get_battery_info().await?))),
            None => Ok(None),
        }
    }

    pub async fn dpi(&self) -> Result<Option<u16>, BoxError> {
        match self.session.feature::<AdjustableDpiFeature>() {
            Some(dpi) => Ok(Some(dpi.get_sensor_dpi(SENSOR).await?)),
            None => Ok(None),
        }
    }

    pub async fn dpi_range(&self) -> Result<Option<DpiRange>, BoxError> {
        let Some(dpi) = self.session.feature::<AdjustableDpiFeature>() else {
            return Ok(None);
        };
        let list = dpi.get_sensor_dpi_list(SENSOR).await?;
        Ok(match list.as_slice() {
            [min, second, .., max] => Some(DpiRange {
                min: *min,
                max: *max,
                step: second - min,
            }),
            _ => None,
        })
    }

    /// How the wheel is set to turn, whoever set it.
    pub async fn wheel(&self) -> Result<Option<Wheel>, BoxError> {
        let Some(smartshift) = self.session.feature::<SmartShiftFeature>() else {
            return Ok(None);
        };
        let now = smartshift.get_ratchet_control_mode().await?;
        Ok(match now.wheel_mode {
            RatchetMode::Freespin => Some(Wheel::Free),
            RatchetMode::Ratchet if now.auto_disengage == SMARTSHIFT_NEVER => Some(Wheel::Ratchet),
            RatchetMode::Ratchet => Some(Wheel::Smartshift),
            _ => None,
        })
    }

    /// The mouse's own SmartShift threshold.
    pub async fn default_smartshift(&self) -> Result<Option<u8>, BoxError> {
        match self.session.feature::<SmartShiftFeature>() {
            Some(smartshift) => {
                let mode = smartshift.get_ratchet_control_mode().await?;
                Ok(Some(mode.auto_disengage_default))
            }
            None => Ok(None),
        }
    }

    /// The Easy-Switch position in use, from 1.
    pub async fn host(&self) -> Result<Option<u8>, BoxError> {
        match self.session.feature::<ChangeHostFeature>() {
            Some(hosts) => Ok(Some(hosts.get_host_info().await?.current_host + 1)),
            None => Ok(None),
        }
    }

    /// Brings the mouse to `settings`, writing only what differs. Default
    /// settings give every control back and restore the original values.
    ///
    /// Settings this mouse cannot take are returned as messages for the user;
    /// an error means the mouse did not answer.
    pub async fn apply(
        &self,
        settings: &Settings,
        originals: &mut Originals,
    ) -> Result<Vec<String>, BoxError> {
        let mut refused = Vec::new();
        self.apply_buttons(settings).await?;
        self.apply_dpi(settings, originals, &mut refused).await?;
        self.apply_smartshift(settings, originals, &mut refused)
            .await?;
        self.apply_wheel(settings, originals, &mut refused).await?;
        self.apply_thumbwheel(settings, originals, &mut refused)
            .await?;
        Ok(refused)
    }

    async fn apply_buttons(&self, settings: &Settings) -> Result<(), BoxError> {
        for button in self.model.buttons {
            let wanted = settings.buttons.get(&button.cid);
            let diverted = wanted.is_some();
            let raw_xy = matches!(wanted, Some(ButtonConfig::Gestures(_)));
            let cid = ControlId(button.cid);
            let now = self.controls.get_cid_reporting(cid).await?;
            if now.diverted == diverted && now.raw_xy == raw_xy {
                continue;
            }
            // Temporary capture only: the persistent bits are never touched.
            let change = CidReportingChange {
                diverted: Some(diverted),
                raw_xy: Some(raw_xy),
                ..CidReportingChange::default()
            };
            self.controls.set_cid_reporting(cid, change).await?;
        }
        Ok(())
    }

    /// The feature, or a refusal if the configuration needs it and it is missing.
    fn need<F: CreatableFeature>(
        &self,
        wanted: bool,
        name: &str,
        refused: &mut Vec<String>,
    ) -> Option<Arc<F>> {
        let feature = self.session.feature();
        if feature.is_none() && wanted {
            refused.push(say!(
                "{name}: this mouse does not have the feature",
                "{name}: questo mouse non ha la funzione"
            ));
        }
        feature
    }

    async fn apply_dpi(
        &self,
        settings: &Settings,
        originals: &mut Originals,
        refused: &mut Vec<String>,
    ) -> Result<(), BoxError> {
        let mut wanted = settings.pointer.dpi;
        if wanted.is_none() && originals.dpi.is_none() {
            return Ok(());
        }
        let Some(dpi) = self.need::<AdjustableDpiFeature>(true, "[pointer] dpi", refused) else {
            return Ok(());
        };
        if let Some(value) = wanted {
            let list = dpi.get_sensor_dpi_list(SENSOR).await?;
            if !list.contains(&value) {
                let range = match list.as_slice() {
                    [first, second, .., last] => {
                        say!("from {first} to {last}, in steps of {}", "da {first} a {last}, a passi di {}"; second - first)
                    }
                    other => format!("{other:?}"),
                };
                refused.push(say!(
                    "[pointer] dpi: {value} is not one of the values of the mouse ({range})",
                    "[pointer] dpi: {value} non è tra i valori del mouse ({range})"
                ));
                wanted = None;
            }
        }
        let now = dpi.get_sensor_dpi(SENSOR).await?;
        if let Some(value) = target(wanted, &mut originals.dpi, now) {
            dpi.set_sensor_dpi(SENSOR, value).await?;
        }
        Ok(())
    }

    async fn apply_smartshift(
        &self,
        settings: &Settings,
        originals: &mut Originals,
        refused: &mut Vec<String>,
    ) -> Result<(), BoxError> {
        let mode = settings.wheel.mode.map(|mode| match mode {
            WheelMode::Free => RatchetMode::Freespin,
            WheelMode::Ratchet => RatchetMode::Ratchet,
        });
        let threshold = settings.wheel.smartshift;
        if mode.is_none()
            && threshold.is_none()
            && originals.ratchet.is_none()
            && originals.smartshift.is_none()
        {
            return Ok(());
        }
        let Some(smartshift) =
            self.need::<SmartShiftFeature>(true, "[wheel] mode, smartshift", refused)
        else {
            return Ok(());
        };
        let now = smartshift.get_ratchet_control_mode().await?;
        let mode = target(mode, &mut originals.ratchet, now.wheel_mode);
        let threshold = target(threshold, &mut originals.smartshift, now.auto_disengage);
        if mode.is_some() || threshold.is_some() {
            // The mouse echoes the mode, and the crate refuses the "unchanged"
            // value 0 in the reply: always name one.
            let mode = Some(mode.unwrap_or(now.wheel_mode));
            smartshift
                .set_ratchet_control_mode(mode, threshold.and_then(NonZeroU8::new), None)
                .await?;
        }
        Ok(())
    }

    async fn apply_wheel(
        &self,
        settings: &Settings,
        originals: &mut Originals,
        refused: &mut Vec<String>,
    ) -> Result<(), BoxError> {
        let wanted = settings.wheel.invert;
        if wanted.is_none() && originals.wheel_invert.is_none() {
            return Ok(());
        }
        let Some(wheel) = self.need::<HiResWheelFeature>(true, "[wheel] invert", refused) else {
            return Ok(());
        };
        let mut mode = wheel.get_wheel_mode().await?;
        if let Some(value) = target(wanted, &mut originals.wheel_invert, mode.inverted) {
            mode.inverted = value;
            wheel.set_wheel_mode(mode).await?;
        }
        Ok(())
    }

    async fn apply_thumbwheel(
        &self,
        settings: &Settings,
        originals: &mut Originals,
        refused: &mut Vec<String>,
    ) -> Result<(), BoxError> {
        let captured = settings.thumbwheel.captured();
        let wanted = settings.thumbwheel.invert;
        let needed = captured || wanted.is_some();
        let Some(thumbwheel) = self.need::<ThumbwheelFeature>(needed, "[thumbwheel]", refused)
        else {
            return Ok(());
        };
        let now = thumbwheel.get_thumbwheel_status().await?;
        let invert = target(
            wanted,
            &mut originals.thumbwheel_invert,
            now.direction_inverted,
        );
        let mode = if captured {
            ThumbwheelReportingMode::Diverted
        } else {
            ThumbwheelReportingMode::Native
        };
        if invert.is_some() || mode != now.reporting_mode {
            thumbwheel
                .set_thumbwheel_reporting(mode, invert.unwrap_or(now.direction_inverted))
                .await?;
        }
        Ok(())
    }
}

fn convert(info: BatteryInfo) -> Battery {
    Battery {
        percent: info.charging_percentage,
        state: match info.status {
            BatteryStatus::Discharging => Charge::Discharging,
            BatteryStatus::Charging
            | BatteryStatus::ChargingNearlyFull
            | BatteryStatus::ChargingSlow => Charge::Charging,
            BatteryStatus::Full => Charge::Full,
            _ => Charge::Error,
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_original_value_comes_back() {
        let mut original = None;
        assert_eq!(target(None, &mut original, 1000), None);
        assert_eq!(target(Some(1600), &mut original, 1000), Some(1600));
        assert_eq!(target(Some(2000), &mut original, 1600), Some(2000));
        // A power cycle brings the mouse back to its own value.
        assert_eq!(target(Some(2000), &mut original, 1000), Some(2000));
        assert_eq!(target(None, &mut original, 2000), Some(1000));
        assert_eq!(target(None, &mut original, 1000), None);
    }
}
