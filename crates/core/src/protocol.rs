//! Messages on the service socket: one JSON object per line each way.

use crate::say;
use serde::{Deserialize, Serialize};

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(tag = "command", rename_all = "kebab-case")]
pub enum Request {
    Status,
    /// Reads the configuration file again.
    Reload,
    /// Answers with the status now and again after every change.
    Watch,
    /// Changes the speed, in the file too.
    SetDpi {
        value: u16,
    },
    /// Changes how the wheel turns, in the file too.
    SetWheel {
        mode: Wheel,
    },
    /// Answers with the configuration file as data.
    Config,
    /// Changes one entry of the file, keeping its comments.
    Set {
        /// `None` for the base settings.
        #[serde(default)]
        profile: Option<String>,
        /// For example `["buttons", "thumb"]`. Empty for the whole profile,
        /// which can only be removed.
        path: Vec<String>,
        /// `None` removes the entry.
        #[serde(default)]
        value: Option<toml::Value>,
    },
}

/// How the main wheel turns.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum Wheel {
    /// Always in steps.
    Ratchet,
    /// In steps, free when spun fast.
    Smartshift,
    Free,
}

impl std::str::FromStr for Wheel {
    type Err = String;

    fn from_str(text: &str) -> Result<Self, String> {
        match text {
            "ratchet" => Ok(Self::Ratchet),
            "smartshift" => Ok(Self::Smartshift),
            "free" => Ok(Self::Free),
            other => Err(say!(
                "wheel \"{other}\": valid values are ratchet, smartshift, free",
                "rotella \"{other}\": valori validi ratchet, smartshift, free"
            )),
        }
    }
}

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(tag = "result", rename_all = "kebab-case")]
pub enum Response {
    Status(Status),
    Config {
        /// Where the file is, for the user to read.
        file: String,
        config: toml::Table,
    },
    Done,
    Error {
        message: String,
    },
}

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct Status {
    /// `None` while no mouse is connected.
    pub mouse: Option<MouseStatus>,
    /// `None` when the base settings are in force.
    pub profile: Option<String>,
    /// Why the current file was refused, if it was.
    pub config_error: Option<String>,
    /// What each control does now, in the model's order.
    pub controls: Vec<Control>,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Control {
    /// Name used in the configuration file.
    pub key: String,
    /// An action as written in the file, or `gestures`.
    pub action: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct MouseStatus {
    pub model: String,
    pub battery: Option<Battery>,
    pub dpi: Option<u16>,
    pub dpi_range: Option<DpiRange>,
    pub wheel: Option<Wheel>,
    /// Easy-Switch position in use, from 1.
    pub host: Option<u8>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct DpiRange {
    pub min: u16,
    pub max: u16,
    pub step: u16,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct Battery {
    pub percent: u8,
    pub state: Charge,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum Charge {
    Discharging,
    Charging,
    Full,
    Error,
}

impl DpiRange {
    pub fn contains(&self, value: u16) -> bool {
        (self.min..=self.max).contains(&value)
            && (value - self.min).is_multiple_of(self.step.max(1))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_change_travels_as_json() {
        let line = r#"{"command":"set","path":["buttons","thumb"],"value":{"click":"menu"}}"#;
        let Request::Set {
            profile,
            path,
            value,
        } = serde_json::from_str(line).unwrap()
        else {
            panic!("not a change");
        };
        assert_eq!((profile, path.len()), (None, 2));
        assert_eq!(value.unwrap()["click"].as_str(), Some("menu"));

        let line = r#"{"command":"set","profile":"web","path":["pointer","dpi"],"value":1600}"#;
        let Request::Set { value, .. } = serde_json::from_str(line).unwrap() else {
            panic!("not a change");
        };
        assert_eq!(value.unwrap().as_integer(), Some(1600));
    }

    #[test]
    fn the_range_has_steps() {
        let range = DpiRange {
            min: 200,
            max: 8000,
            step: 50,
        };
        for (value, expected) in [
            (200, true),
            (1250, true),
            (8000, true),
            (1234, false),
            (150, false),
            (8050, false),
        ] {
            assert_eq!(range.contains(value), expected, "{value}");
        }
    }
}
