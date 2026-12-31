//! Decides when to tell the user about the battery.

use crate::protocol::{Battery, Charge};

/// The mouse reports steps of 5%.
const LOW: u8 = 15;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Alert {
    Low,
    Full,
}

/// Tells each thing once per charge or discharge.
#[derive(Default)]
pub struct Alerts {
    last: Option<Charge>,
    warned_low: bool,
}

impl Alerts {
    pub fn update(&mut self, battery: Battery) -> Option<Alert> {
        let last = self.last.replace(battery.state);
        match battery.state {
            // Hovering around the threshold must not warn twice.
            Charge::Discharging if battery.percent <= LOW && !self.warned_low => {
                self.warned_low = true;
                Some(Alert::Low)
            }
            Charge::Discharging => None,
            state => {
                self.warned_low = false;
                // Not for a mouse found already full.
                (state == Charge::Full && last == Some(Charge::Charging)).then_some(Alert::Full)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run(readings: &[(u8, Charge)]) -> Vec<Option<Alert>> {
        let mut alerts = Alerts::default();
        readings
            .iter()
            .map(|&(percent, state)| alerts.update(Battery { percent, state }))
            .collect()
    }

    #[test]
    fn warns_once_until_charged() {
        use Charge::{Charging, Discharging};
        assert_eq!(
            run(&[
                (20, Discharging),
                (15, Discharging),
                (20, Discharging),
                (10, Discharging),
                (10, Charging),
                (10, Discharging)
            ]),
            [None, Some(Alert::Low), None, None, None, Some(Alert::Low)]
        );
    }

    #[test]
    fn tells_when_a_charge_ends() {
        use Charge::{Charging, Full};
        assert_eq!(
            run(&[(95, Charging), (100, Full), (100, Full)]),
            [None, Some(Alert::Full), None]
        );
        assert_eq!(run(&[(100, Full)]), [None]);
    }
}
