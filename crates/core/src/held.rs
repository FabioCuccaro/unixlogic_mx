//! Turns "buttons held right now" snapshots into presses and releases.

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Change {
    Pressed(u16),
    Released(u16),
}

/// The set of diverted buttons currently held.
#[derive(Debug, Default)]
pub struct HeldButtons(Vec<u16>);

impl HeldButtons {
    pub fn is_empty(&self) -> bool {
        self.0.is_empty()
    }

    /// Applies a snapshot, where 0 marks an empty slot. Releases come first.
    pub fn update(&mut self, snapshot: &[u16]) -> Vec<Change> {
        let mut now: Vec<u16> = Vec::new();
        for &cid in snapshot {
            if cid != 0 && !now.contains(&cid) {
                now.push(cid);
            }
        }
        let released = self.0.iter().filter(|cid| !now.contains(cid));
        let pressed = now.iter().filter(|cid| !self.0.contains(cid));
        let changes = released
            .map(|&cid| Change::Released(cid))
            .chain(pressed.map(|&cid| Change::Pressed(cid)))
            .collect();
        self.0 = now;
        changes
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use Change::{Pressed, Released};

    const THUMB: u16 = 0x00C3;
    const BACK: u16 = 0x0053;

    #[test]
    fn press_then_release() {
        let mut held = HeldButtons::default();
        assert_eq!(held.update(&[THUMB, 0, 0, 0]), [Pressed(THUMB)]);
        assert_eq!(held.update(&[THUMB, 0, 0, 0]), []);
        assert_eq!(held.update(&[0; 4]), [Released(THUMB)]);
    }

    #[test]
    fn overlapping_buttons_change_independently() {
        let mut held = HeldButtons::default();
        held.update(&[THUMB, 0, 0, 0]);
        assert_eq!(held.update(&[THUMB, BACK, 0, 0]), [Pressed(BACK)]);
        assert_eq!(held.update(&[BACK, 0, 0, 0]), [Released(THUMB)]);
    }

    #[test]
    fn a_swap_reports_the_release_first() {
        let mut held = HeldButtons::default();
        held.update(&[THUMB, 0, 0, 0]);
        assert_eq!(
            held.update(&[BACK, 0, 0, 0]),
            [Released(THUMB), Pressed(BACK)]
        );
    }

    #[test]
    fn a_lost_connection_releases_everything() {
        let mut held = HeldButtons::default();
        held.update(&[THUMB, BACK, 0, 0]);
        assert_eq!(held.update(&[]), [Released(THUMB), Released(BACK)]);
    }
}
