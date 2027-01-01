//! The configuration file: parsing, validation and profile resolution.

use std::collections::BTreeMap;

use serde::{
    Deserialize, Deserializer,
    de::{MapAccess, Visitor, value::MapAccessDeserializer},
};

use crate::{action::Action, language, model::Model, say};

/// Written by `unixlogicctl init`.
pub fn example() -> &'static str {
    if language::italian() {
        EXAMPLE_ITALIAN
    } else {
        EXAMPLE
    }
}

pub(crate) const EXAMPLE: &str = include_str!("../example.toml");
pub(crate) const EXAMPLE_ITALIAN: &str = include_str!("../example.it.toml");

const DEFAULT_GESTURE_DISTANCE: u32 = 200;
const DEFAULT_THUMBWHEEL_STEP: u32 = 15;

#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Config {
    pub pointer: Pointer,
    pub wheel: Wheel,
    pub thumbwheel: Thumbwheel,
    pub gestures: Gestures,
    pub buttons: BTreeMap<String, ButtonConfig>,
    pub profiles: BTreeMap<String, Profile>,
}

/// Settings left out are not touched on the mouse.
#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Pointer {
    pub dpi: Option<u16>,
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Wheel {
    pub invert: Option<bool>,
    pub mode: Option<WheelMode>,
    /// Wheel speed at which SmartShift frees the wheel; 255 means never.
    pub smartshift: Option<u8>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum WheelMode {
    Free,
    Ratchet,
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Thumbwheel {
    pub invert: Option<bool>,
    pub left: Option<Action>,
    pub right: Option<Action>,
    /// Rotation needed to run the action once.
    pub step: Option<u32>,
}

impl Thumbwheel {
    /// Whether rotation must reach the service instead of scrolling.
    pub fn captured(&self) -> bool {
        [&self.left, &self.right]
            .into_iter()
            .flatten()
            .any(|action| *action != Action::Default)
    }

    pub fn step(&self) -> u32 {
        self.step.unwrap_or(DEFAULT_THUMBWHEEL_STEP)
    }
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Gestures {
    pub distance: Option<u32>,
}

impl Gestures {
    /// Movement, in sensor counts, that turns a press into a gesture.
    pub fn distance(&self) -> u32 {
        self.distance.unwrap_or(DEFAULT_GESTURE_DISTANCE)
    }
}

/// Either one action, held with the button, or one per gesture.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ButtonConfig {
    Single(Action),
    Gestures(Box<GestureActions>),
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct GestureActions {
    pub click: Option<Action>,
    pub left: Option<Action>,
    pub right: Option<Action>,
    pub up: Option<Action>,
    pub down: Option<Action>,
}

impl<'de> Deserialize<'de> for ButtonConfig {
    fn deserialize<D: Deserializer<'de>>(deserializer: D) -> Result<Self, D::Error> {
        struct ButtonVisitor;

        // By hand, because an untagged enum would hide the real mistake.
        impl<'de> Visitor<'de> for ButtonVisitor {
            type Value = ButtonConfig;

            fn expecting(&self, f: &mut std::fmt::Formatter) -> std::fmt::Result {
                f.write_str(&say!(
                    "an action in quotes or a table of gestures (click, left, right, up, down)",
                    "un'azione tra virgolette o una tabella di gesti (click, left, right, up, down)"
                ))
            }

            fn visit_str<E: serde::de::Error>(self, text: &str) -> Result<Self::Value, E> {
                text.parse().map(ButtonConfig::Single).map_err(E::custom)
            }

            fn visit_map<A: MapAccess<'de>>(self, map: A) -> Result<Self::Value, A::Error> {
                GestureActions::deserialize(MapAccessDeserializer::new(map))
                    .map(|actions| ButtonConfig::Gestures(Box::new(actions)))
            }
        }

        deserializer.deserialize_any(ButtonVisitor)
    }
}

/// Changes that apply while one of `apps` has the focus.
#[derive(Clone, Debug, Default, PartialEq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Profile {
    /// Window classes, compared ignoring case.
    pub apps: Vec<String>,
    pub pointer: Pointer,
    pub wheel: Wheel,
    pub thumbwheel: Thumbwheel,
    pub buttons: BTreeMap<String, ButtonConfig>,
}

/// The settings in force for one window.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Settings {
    /// `None` when no profile matched.
    pub profile: Option<String>,
    pub pointer: Pointer,
    pub wheel: Wheel,
    pub thumbwheel: Thumbwheel,
    pub gesture_distance: u32,
    /// By HID++ control id, holding only the buttons to capture.
    pub buttons: BTreeMap<u16, ButtonConfig>,
}

impl Config {
    /// Parses and validates a file against what `model` offers.
    pub fn parse(text: &str, model: &Model) -> Result<Self, String> {
        let config: Self =
            toml::from_str(text).map_err(|error| error.to_string().trim_end().to_owned())?;
        config.validate(model)?;
        Ok(config)
    }

    fn validate(&self, model: &Model) -> Result<(), String> {
        if self.gestures.distance == Some(0) {
            return Err(say!(
                "[gestures] distance: must be greater than 0",
                "[gestures] distance: deve essere maggiore di 0"
            ));
        }
        validate_section(
            "",
            &self.pointer,
            &self.wheel,
            &self.thumbwheel,
            &self.buttons,
            model,
        )?;
        let mut owners: BTreeMap<String, &str> = BTreeMap::new();
        for (name, profile) in &self.profiles {
            let place = say!("profile \"{name}\", ", "profilo \"{name}\", ");
            if profile.apps.is_empty() {
                return Err(say!(
                    "{place}apps: at least one application is needed",
                    "{place}apps: serve almeno un'applicazione"
                ));
            }
            for app in &profile.apps {
                if let Some(other) = owners.insert(app.to_lowercase(), name) {
                    return Err(say!(
                        "{place}apps: \"{app}\" is already in profile \"{other}\"",
                        "{place}apps: \"{app}\" è già nel profilo \"{other}\""
                    ));
                }
            }
            validate_section(
                &place,
                &profile.pointer,
                &profile.wheel,
                &profile.thumbwheel,
                &profile.buttons,
                model,
            )?;
        }
        Ok(())
    }

    /// The settings for a window class: the base, overridden by its profile.
    pub fn resolve(&self, app: Option<&str>, model: &Model) -> Settings {
        let profile = app.and_then(|app| {
            let app = app.to_lowercase();
            self.profiles
                .iter()
                .find(|(_, profile)| profile.apps.iter().any(|name| name.to_lowercase() == app))
        });
        let empty = Profile::default();
        let over = profile.map_or(&empty, |(_, profile)| profile);
        let mut buttons = self.buttons.clone();
        buttons.extend(over.buttons.clone());
        Settings {
            profile: profile.map(|(name, _)| name.clone()),
            pointer: Pointer {
                dpi: over.pointer.dpi.or(self.pointer.dpi),
            },
            wheel: Wheel {
                invert: over.wheel.invert.or(self.wheel.invert),
                mode: over.wheel.mode.or(self.wheel.mode),
                smartshift: over.wheel.smartshift.or(self.wheel.smartshift),
            },
            thumbwheel: Thumbwheel {
                invert: over.thumbwheel.invert.or(self.thumbwheel.invert),
                left: over
                    .thumbwheel
                    .left
                    .clone()
                    .or(self.thumbwheel.left.clone()),
                right: over
                    .thumbwheel
                    .right
                    .clone()
                    .or(self.thumbwheel.right.clone()),
                step: over.thumbwheel.step.or(self.thumbwheel.step),
            },
            gesture_distance: self.gestures.distance(),
            buttons: buttons
                .into_iter()
                .filter(|(_, button)| *button != ButtonConfig::Single(Action::Default))
                .filter_map(|(key, button)| Some((model.button(&key)?.cid, button)))
                .collect(),
        }
    }
}

fn validate_section(
    place: &str,
    pointer: &Pointer,
    wheel: &Wheel,
    thumbwheel: &Thumbwheel,
    buttons: &BTreeMap<String, ButtonConfig>,
    model: &Model,
) -> Result<(), String> {
    if pointer.dpi == Some(0) {
        return Err(say!(
            "{place}[pointer] dpi: must be greater than 0",
            "{place}[pointer] dpi: deve essere maggiore di 0"
        ));
    }
    if wheel.smartshift == Some(0) {
        return Err(say!(
            "{place}[wheel] smartshift: must be from 1 to 255",
            "{place}[wheel] smartshift: deve essere da 1 a 255"
        ));
    }
    if thumbwheel.step == Some(0) {
        return Err(say!(
            "{place}[thumbwheel] step: must be greater than 0",
            "{place}[thumbwheel] step: deve essere maggiore di 0"
        ));
    }
    for (key, button) in buttons {
        if model.button(key).is_none() {
            let valid: Vec<&str> = model.buttons.iter().map(|button| button.key).collect();
            return Err(say!(
                "{place}[buttons] {key}: unknown button. Valid: {}",
                "{place}[buttons] {key}: pulsante sconosciuto. Validi: {}";
                valid.join(", ")
            ));
        }
        if let ButtonConfig::Gestures(gestures) = button {
            let all = [
                &gestures.click,
                &gestures.left,
                &gestures.right,
                &gestures.up,
                &gestures.down,
            ];
            // A captured button cannot also behave as the mouse decides.
            if all
                .into_iter()
                .flatten()
                .any(|action| *action == Action::Default)
            {
                return Err(say!(
                    "{place}[buttons] {key}: \"default\" is not possible inside gestures; use \"none\" or remove the entry",
                    "{place}[buttons] {key}: \"default\" non è possibile dentro i gesti; usa \"none\" o togli la voce"
                ));
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::MX_MASTER_3S;

    const THUMB: u16 = 0x00C3;
    const BACK: u16 = 0x0053;

    fn parse(text: &str) -> Result<Config, String> {
        Config::parse(text, &MX_MASTER_3S)
    }

    #[test]
    fn empty_file_captures_nothing() {
        let settings = parse("").unwrap().resolve(None, &MX_MASTER_3S);
        assert!(settings.buttons.is_empty());
        assert!(!settings.thumbwheel.captured());
        assert_eq!(settings.pointer.dpi, None);
    }

    #[test]
    fn the_example_is_valid() {
        let config = parse(EXAMPLE).unwrap();
        let settings = config.resolve(None, &MX_MASTER_3S);
        assert_eq!(settings.buttons.len(), 3);
        assert!(matches!(
            settings.buttons[&THUMB],
            ButtonConfig::Gestures(_)
        ));
        assert_eq!(parse(EXAMPLE_ITALIAN).unwrap(), config);
    }

    #[test]
    fn mistakes_name_the_culprit() {
        for (text, expected) in [
            ("[buttons]\nleft = \"none\"", "unknown button"),
            ("[buttons]\nthumb = \"volumeup\"", "volumeup"),
            ("[buttons]\nthumb = { lfet = \"none\" }", "lfet"),
            (
                "[buttons]\nthumb = { left = \"default\" }",
                "inside gestures",
            ),
            ("[buttons]\nthumb = 3", "an action in quotes"),
            ("[pointer]\ndpi = 0", "greater than 0"),
            ("[pointer]\nspeed = 3", "speed"),
            ("[wheel]\nmode = \"fast\"", "fast"),
            ("[thumbwheel]\nstep = 0", "step"),
            ("[gestures]\ndistance = 0", "distance"),
            ("[profiles.a]\n", "at least one application"),
            (
                "[profiles.a]\napps=[\"X\"]\n[profiles.b]\napps=[\"x\"]",
                "already in profile",
            ),
            ("[pointer", "line 1"),
        ] {
            let error = parse(text).unwrap_err();
            assert!(error.contains(expected), "{text:?} -> {error}");
        }
    }

    #[test]
    fn a_profile_overrides_only_what_it_names() {
        let config = parse(
            "[pointer]\ndpi = 1000\n[wheel]\ninvert = true\n\
             [buttons]\nback = \"volume-down\"\nthumb = \"menu\"\n\
             [profiles.web]\napps = [\"Brave-Browser\"]\npointer.dpi = 1600\n\
             buttons.back = \"default\"",
        )
        .unwrap();

        let base = config.resolve(Some("foot"), &MX_MASTER_3S);
        assert_eq!(
            (base.profile.as_deref(), base.pointer.dpi),
            (None, Some(1000))
        );
        assert!(base.buttons.contains_key(&BACK));

        let web = config.resolve(Some("brave-browser"), &MX_MASTER_3S);
        assert_eq!(
            (web.profile.as_deref(), web.pointer.dpi),
            (Some("web"), Some(1600))
        );
        assert_eq!(web.wheel.invert, Some(true));
        assert!(!web.buttons.contains_key(&BACK));
        assert!(web.buttons.contains_key(&THUMB));
    }
}
