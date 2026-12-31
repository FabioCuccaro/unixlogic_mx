//! Decides when to warn about a low battery.

use crate::protocol::{Battery, Charge};

/// The mouse reports steps of 5%.
const LOW: u8 = 15;

/// Warns once per discharge.
#[derive(Default)]
pub struct LowBattery {
    warned: bool,
}

impl LowBattery {
    /// Returns whether to warn now.
    pub fn update(&mut self, battery: Battery) -> bool {
        let low = battery.state == Charge::Discharging && battery.percent <= LOW;
        let warn = low && !self.warned;
        // Hovering around the threshold must not warn twice; charging resets.
        if warn || battery.state != Charge::Discharging {
            self.warned = low;
        }
        warn
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn warns_once_until_charged() {
        let mut low = LowBattery::default();
        let mut update = |percent, state| low.update(Battery { percent, state });
        assert!(!update(20, Charge::Discharging));
        assert!(update(15, Charge::Discharging));
        assert!(!update(20, Charge::Discharging));
        assert!(!update(10, Charge::Discharging));
        assert!(!update(10, Charge::Charging));
        assert!(update(10, Charge::Discharging));
    }
}
