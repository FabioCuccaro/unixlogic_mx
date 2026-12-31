//! Turns what the mouse reports into actions to run.

use std::collections::BTreeMap;

use crate::{
    action::Action,
    config::{ButtonConfig, GestureActions, Settings},
    held::{Change, HeldButtons},
};

/// What to do with an action.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Step {
    /// Start it and keep it going until `Release`.
    Press(Action),
    Release(Action),
    /// Run it once.
    Tap(Action),
}

/// A button currently held.
enum Hold {
    Single(Action),
    Gesture(GestureHold),
}

struct GestureHold {
    actions: GestureActions,
    /// The first report after a press may carry movement from before it.
    first_skipped: bool,
    moved: (i64, i64),
    fired: bool,
}

/// Remembers what is held, so a release always matches its press even if the
/// settings changed in between.
#[derive(Default)]
pub struct Engine {
    settings: Settings,
    held: HeldButtons,
    holds: BTreeMap<u16, Hold>,
    rotation: i64,
}

impl Engine {
    pub fn new(settings: Settings) -> Self {
        Self {
            settings,
            ..Self::default()
        }
    }

    pub fn settings(&self) -> &Settings {
        &self.settings
    }

    /// Whether no captured button is held. Settings should reach the mouse only
    /// then: a button given back while held would never report its release.
    pub fn idle(&self) -> bool {
        self.held.is_empty()
    }

    /// Applies to the next press; buttons already held keep their action.
    pub fn set_settings(&mut self, settings: Settings) {
        self.settings = settings;
        self.rotation = 0;
    }

    /// Takes the list of captured buttons held right now.
    pub fn buttons(&mut self, snapshot: &[u16]) -> Vec<Step> {
        self.held
            .update(snapshot)
            .into_iter()
            .filter_map(|change| match change {
                Change::Pressed(cid) => self.press(cid),
                Change::Released(cid) => self.release(cid),
            })
            .collect()
    }

    /// Releases everything, for a disconnection or a stop.
    pub fn release_all(&mut self) -> Vec<Step> {
        self.held.update(&[]);
        self.rotation = 0;
        std::mem::take(&mut self.holds)
            .into_values()
            .filter_map(|hold| match hold {
                Hold::Single(action) => Some(Step::Release(action)),
                // The press was cut short: it is not a click.
                Hold::Gesture(_) => None,
            })
            .collect()
    }

    fn press(&mut self, cid: u16) -> Option<Step> {
        match self.settings.buttons.get(&cid)?.clone() {
            ButtonConfig::Single(action) => {
                self.holds.insert(cid, Hold::Single(action.clone()));
                Some(Step::Press(action))
            }
            ButtonConfig::Gestures(actions) => {
                let hold = GestureHold {
                    actions: *actions,
                    first_skipped: false,
                    moved: (0, 0),
                    fired: false,
                };
                self.holds.insert(cid, Hold::Gesture(hold));
                None
            }
        }
    }

    fn release(&mut self, cid: u16) -> Option<Step> {
        match self.holds.remove(&cid)? {
            Hold::Single(action) => Some(Step::Release(action)),
            Hold::Gesture(hold) if hold.fired => None,
            Hold::Gesture(hold) => hold.actions.click.map(Step::Tap),
        }
    }

    /// Takes movement made while a gesture button is held. Right and down are
    /// positive. Each press runs at most one gesture.
    pub fn movement(&mut self, dx: i16, dy: i16) -> Vec<Step> {
        let distance = i64::from(self.settings.gesture_distance);
        let mut steps = Vec::new();
        for hold in self.holds.values_mut() {
            let Hold::Gesture(hold) = hold else { continue };
            if !std::mem::replace(&mut hold.first_skipped, true) || hold.fired {
                continue;
            }
            hold.moved.0 += i64::from(dx);
            hold.moved.1 += i64::from(dy);
            let (x, y) = hold.moved;
            if x.abs().max(y.abs()) < distance {
                continue;
            }
            hold.fired = true;
            let action = match (x.abs() >= y.abs(), x > 0, y > 0) {
                (true, true, _) => &hold.actions.right,
                (true, false, _) => &hold.actions.left,
                (false, _, true) => &hold.actions.down,
                (false, _, false) => &hold.actions.up,
            };
            steps.extend(action.clone().map(Step::Tap));
        }
        steps
    }

    /// Takes thumb wheel rotation, positive towards the right.
    pub fn thumbwheel(&mut self, rotation: i16) -> Vec<Step> {
        let rotation = i64::from(rotation);
        // Turning back starts over instead of first undoing the remainder.
        if rotation.signum() * self.rotation.signum() < 0 {
            self.rotation = 0;
        }
        self.rotation += rotation;
        let step = i64::from(self.settings.thumbwheel.step());
        let action = if self.rotation > 0 {
            &self.settings.thumbwheel.right
        } else {
            &self.settings.thumbwheel.left
        };
        let times = usize::try_from(self.rotation.abs() / step).unwrap_or(0);
        self.rotation %= step;
        action
            .clone()
            .map(|action| vec![Step::Tap(action); times])
            .unwrap_or_default()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{config::Config, model::MX_MASTER_3S};

    const THUMB: u16 = 0x00C3;
    const FORWARD: u16 = 0x0056;

    fn engine(text: &str) -> Engine {
        Engine::new(settings(text))
    }

    fn settings(text: &str) -> Settings {
        Config::parse(text, &MX_MASTER_3S)
            .unwrap()
            .resolve(None, &MX_MASTER_3S)
    }

    fn action(text: &str) -> Action {
        text.parse().unwrap()
    }

    const GESTURES: &str = "[buttons]\nthumb = { click = \"menu\", left = \"workspace-previous\", \
                            right = \"workspace-next\", up = \"mute\" }\n[gestures]\ndistance = 100";

    #[test]
    fn a_single_action_lasts_as_long_as_the_button() {
        let mut engine = engine("[buttons]\nforward = \"volume-up\"");
        assert_eq!(
            engine.buttons(&[FORWARD]),
            [Step::Press(action("volume-up"))]
        );
        assert_eq!(engine.buttons(&[FORWARD]), []);
        assert_eq!(engine.buttons(&[]), [Step::Release(action("volume-up"))]);
    }

    #[test]
    fn a_still_press_is_a_click() {
        let mut engine = engine(GESTURES);
        assert_eq!(engine.buttons(&[THUMB]), []);
        engine.movement(3, -4);
        engine.movement(20, 0);
        assert_eq!(engine.buttons(&[]), [Step::Tap(action("menu"))]);
    }

    #[test]
    fn each_direction_runs_once_per_press() {
        for (dx, dy, expected) in [
            (-60, 5, Some("workspace-previous")),
            (60, -5, Some("workspace-next")),
            (5, -60, Some("mute")),
            (5, 60, None), // "down" is not configured
        ] {
            let mut engine = engine(GESTURES);
            engine.buttons(&[THUMB]);
            engine.movement(0, 0);
            assert_eq!(engine.movement(dx, dy), []);
            let expected: Vec<Step> = expected
                .map(|text| Step::Tap(action(text)))
                .into_iter()
                .collect();
            assert_eq!(engine.movement(dx, dy), expected);
            assert_eq!(engine.movement(dx, dy), []);
            assert_eq!(engine.buttons(&[]), [], "a gesture is not also a click");
        }
    }

    /// Seen on the real mouse: dy -1080 on a press without movement.
    #[test]
    fn the_jump_after_a_press_is_ignored() {
        let mut engine = engine(GESTURES);
        for _ in 0..2 {
            engine.buttons(&[THUMB]);
            assert_eq!(engine.movement(-11, -1080), []);
            assert_eq!(engine.buttons(&[]), [Step::Tap(action("menu"))]);
        }
    }

    #[test]
    fn a_release_matches_its_press_after_a_reload() {
        let mut engine = engine("[buttons]\nforward = \"volume-up\"");
        engine.buttons(&[FORWARD]);
        engine.set_settings(settings(""));
        assert_eq!(engine.buttons(&[]), [Step::Release(action("volume-up"))]);
        assert_eq!(engine.buttons(&[FORWARD]), []);
    }

    #[test]
    fn a_disconnection_releases_without_clicking() {
        let mut engine = engine(&format!("{GESTURES}\n[buttons.forward]\nclick = \"none\""));
        engine.buttons(&[THUMB, FORWARD]);
        assert_eq!(engine.release_all(), []);

        let mut engine = self::engine("[buttons]\nforward = \"volume-up\"");
        engine.buttons(&[FORWARD]);
        assert_eq!(engine.release_all(), [Step::Release(action("volume-up"))]);
        assert_eq!(engine.buttons(&[]), []);
    }

    #[test]
    fn thumb_wheel_steps_accumulate() {
        let mut engine = engine("[thumbwheel]\nright = \"next-track\"\nstep = 10");
        assert_eq!(engine.thumbwheel(6), []);
        assert_eq!(engine.thumbwheel(6), [Step::Tap(action("next-track"))]);
        assert_eq!(engine.thumbwheel(28).len(), 3);
        assert_eq!(engine.thumbwheel(-50), [], "\"left\" is not configured");
    }
}
