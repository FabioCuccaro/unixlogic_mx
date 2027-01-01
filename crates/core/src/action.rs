//! What a button, a gesture or the thumb wheel can do.

use std::{fmt, str::FromStr};

use serde::Deserialize;

use crate::{keys, say};

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(try_from = "String")]
pub enum Action {
    /// Leave the control to the mouse: it is not captured.
    Default,
    /// Capture the control and do nothing.
    Nothing,
    /// Hold these keys for as long as the button is held.
    Keys(Vec<u16>),
    Command(String),
    Workspace(Workspace),
    /// Open the Omarchy menu, optionally at a page.
    Menu(Option<String>),
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Workspace {
    Previous,
    Next,
    Number(u32),
}

/// Names for single media keys.
const MEDIA: &[(&str, u16)] = &[
    ("volume-up", keys::VOLUME_UP),
    ("volume-down", keys::VOLUME_DOWN),
    ("mute", keys::MUTE),
    ("play-pause", keys::PLAY_PAUSE),
    ("next-track", keys::NEXT_TRACK),
    ("previous-track", keys::PREVIOUS_TRACK),
];

/// Writes the action as it appears in the configuration file.
impl fmt::Display for Action {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Self::Default => f.write_str("default"),
            Self::Nothing => f.write_str("none"),
            Self::Command(command) => write!(f, "command:{command}"),
            Self::Workspace(Workspace::Previous) => f.write_str("workspace-previous"),
            Self::Workspace(Workspace::Next) => f.write_str("workspace-next"),
            Self::Workspace(Workspace::Number(number)) => write!(f, "workspace:{number}"),
            Self::Menu(None) => f.write_str("menu"),
            Self::Menu(Some(page)) => write!(f, "menu:{page}"),
            Self::Keys(codes) => {
                if let Some((name, _)) = MEDIA.iter().find(|(_, code)| *codes == [*code]) {
                    return f.write_str(name);
                }
                let names: Vec<String> = codes
                    .iter()
                    .map(|&code| keys::name(code).unwrap_or_else(|| code.to_string()))
                    .collect();
                write!(f, "key:{}", names.join("+"))
            }
        }
    }
}

impl TryFrom<String> for Action {
    type Error = String;

    fn try_from(text: String) -> Result<Self, String> {
        text.parse()
    }
}

impl FromStr for Action {
    type Err = String;

    fn from_str(text: &str) -> Result<Self, String> {
        if let Some((kind, value)) = text.split_once(':') {
            let value = value.trim();
            return match kind.trim() {
                _ if value.is_empty() => Err(say!(
                    "action \"{text}\": the value after the colon is missing",
                    "azione \"{text}\": manca il valore dopo i due punti"
                )),
                "key" => parse_keys(value).map(Self::Keys),
                "command" => Ok(Self::Command(value.to_owned())),
                "menu" => Ok(Self::Menu(Some(value.to_owned()))),
                "workspace" => match value.parse() {
                    Ok(number) if number > 0 => Ok(Self::Workspace(Workspace::Number(number))),
                    _ => Err(say!(
                        "workspace \"{value}\" is not valid: use a number from 1 up",
                        "workspace \"{value}\" non valido: serve un numero da 1 in su"
                    )),
                },
                other => Err(unknown(other)),
            };
        }
        let text = text.trim();
        if let Some((_, code)) = MEDIA.iter().find(|(name, _)| *name == text) {
            return Ok(Self::Keys(vec![*code]));
        }
        Ok(match text {
            "default" => Self::Default,
            "none" => Self::Nothing,
            "workspace-next" => Self::Workspace(Workspace::Next),
            "workspace-previous" => Self::Workspace(Workspace::Previous),
            "menu" => Self::Menu(None),
            other => return Err(unknown(other)),
        })
    }
}

fn unknown(name: &str) -> String {
    say!(
        "action \"{name}\" is unknown. Valid: default, none, volume-up, volume-down, mute, \
         play-pause, next-track, previous-track, workspace-next, workspace-previous, \
         workspace:N, menu, menu:PAGE, key:CTRL+C, command:COMMAND",
        "azione \"{name}\" sconosciuta. Valide: default, none, volume-up, volume-down, mute, \
         play-pause, next-track, previous-track, workspace-next, workspace-previous, \
         workspace:N, menu, menu:PAGINA, key:CTRL+C, command:COMANDO"
    )
}

fn parse_keys(text: &str) -> Result<Vec<u16>, String> {
    text.split('+')
        .map(|name| {
            let name = name.trim();
            keys::code(name).ok_or_else(|| {
                say!(
                    "key \"{name}\" is unknown in \"{text}\"",
                    "tasto \"{name}\" sconosciuto in \"{text}\""
                )
            })
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_every_kind() {
        let parse = |text: &str| text.parse::<Action>().unwrap();
        assert_eq!(parse("default"), Action::Default);
        assert_eq!(parse("none"), Action::Nothing);
        assert_eq!(parse("volume-up"), Action::Keys(vec![115]));
        assert_eq!(parse("key:CTRL + shift+T"), Action::Keys(vec![29, 42, 20]));
        assert_eq!(
            parse("workspace:3"),
            Action::Workspace(Workspace::Number(3))
        );
        assert_eq!(parse("menu:system"), Action::Menu(Some("system".into())));
        // Only the first colon separates the kind from the value.
        assert_eq!(
            parse("command:echo a:b"),
            Action::Command("echo a:b".into())
        );
    }

    #[test]
    fn writes_what_it_reads() {
        for text in [
            "default",
            "none",
            "volume-up",
            "previous-track",
            "key:CTRL+SHIFT+T",
            "workspace-next",
            "workspace:3",
            "menu",
            "menu:system",
            "command:echo a:b",
        ] {
            assert_eq!(text.parse::<Action>().unwrap().to_string(), text);
        }
    }

    #[test]
    fn explains_mistakes() {
        let error = |text: &str| text.parse::<Action>().unwrap_err();
        assert!(error("volumeup").contains("volume-up"));
        assert!(error("key:CTRL+FOO").contains("\"FOO\""));
        assert!(error("command:").contains("is missing"));
        assert!(error("workspace:0").contains("from 1 up"));
    }
}
