//! What a button, a gesture or the thumb wheel can do.

use std::str::FromStr;

use serde::Deserialize;

use crate::keys;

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
                _ if value.is_empty() => Err(format!(
                    "azione \"{text}\": manca il valore dopo i due punti"
                )),
                "key" => parse_keys(value).map(Self::Keys),
                "command" => Ok(Self::Command(value.to_owned())),
                "menu" => Ok(Self::Menu(Some(value.to_owned()))),
                "workspace" => match value.parse() {
                    Ok(number) if number > 0 => Ok(Self::Workspace(Workspace::Number(number))),
                    _ => Err(format!(
                        "workspace \"{value}\" non valido: serve un numero da 1 in su"
                    )),
                },
                other => Err(unknown(other)),
            };
        }
        Ok(match text.trim() {
            "default" => Self::Default,
            "none" => Self::Nothing,
            "volume-up" => Self::Keys(vec![keys::VOLUME_UP]),
            "volume-down" => Self::Keys(vec![keys::VOLUME_DOWN]),
            "mute" => Self::Keys(vec![keys::MUTE]),
            "play-pause" => Self::Keys(vec![keys::PLAY_PAUSE]),
            "next-track" => Self::Keys(vec![keys::NEXT_TRACK]),
            "previous-track" => Self::Keys(vec![keys::PREVIOUS_TRACK]),
            "workspace-next" => Self::Workspace(Workspace::Next),
            "workspace-previous" => Self::Workspace(Workspace::Previous),
            "menu" => Self::Menu(None),
            other => return Err(unknown(other)),
        })
    }
}

fn unknown(name: &str) -> String {
    format!(
        "azione \"{name}\" sconosciuta. Valide: default, none, volume-up, volume-down, mute, \
         play-pause, next-track, previous-track, workspace-next, workspace-previous, \
         workspace:N, menu, menu:PAGINA, key:CTRL+C, command:COMANDO"
    )
}

fn parse_keys(text: &str) -> Result<Vec<u16>, String> {
    text.split('+')
        .map(|name| {
            let name = name.trim();
            keys::code(name).ok_or_else(|| format!("tasto \"{name}\" sconosciuto in \"{text}\""))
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
    fn explains_mistakes() {
        let error = |text: &str| text.parse::<Action>().unwrap_err();
        assert!(error("volumeup").contains("volume-up"));
        assert!(error("key:CTRL+FOO").contains("\"FOO\""));
        assert!(error("command:").contains("manca il valore"));
        assert!(error("workspace:0").contains("da 1 in su"));
    }
}
