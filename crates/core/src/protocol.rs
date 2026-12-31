//! Messages on the service socket: one JSON object per line each way.

use serde::{Deserialize, Serialize};

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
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
            other => Err(format!(
                "rotella \"{other}\": valori validi ratchet, smartshift, free"
            )),
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "result", rename_all = "kebab-case")]
pub enum Response {
    Status(Status),
    Done,
    Error { message: String },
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
