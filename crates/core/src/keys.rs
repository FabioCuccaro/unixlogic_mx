//! Names of the keys a configuration may press, as Linux input codes.

const NAMED: &[(&str, u16)] = &[
    ("CTRL", 29),
    ("SHIFT", 42),
    ("ALT", 56),
    ("SUPER", 125),
    ("ALTGR", 100),
    ("ESC", 1),
    ("MINUS", 12),
    ("EQUAL", 13),
    ("BACKSPACE", 14),
    ("TAB", 15),
    ("ENTER", 28),
    ("COMMA", 51),
    ("PERIOD", 52),
    ("SLASH", 53),
    ("SPACE", 57),
    ("HOME", 102),
    ("UP", 103),
    ("PAGEUP", 104),
    ("LEFT", 105),
    ("RIGHT", 106),
    ("END", 107),
    ("DOWN", 108),
    ("PAGEDOWN", 109),
    ("INSERT", 110),
    ("DELETE", 111),
    ("PRINT", 99),
];

/// Input code of a named key, ignoring case.
pub fn code(name: &str) -> Option<u16> {
    let name = name.to_ascii_uppercase();
    let single = |c: char| -> Option<u16> {
        // Physical rows, in input-code order.
        for (first, row) in [
            (2, "1234567890"),
            (16, "QWERTYUIOP"),
            (30, "ASDFGHJKL"),
            (44, "ZXCVBNM"),
        ] {
            if let Some(offset) = row.find(c) {
                return Some(first + u16::try_from(offset).ok()?);
            }
        }
        None
    };
    let mut chars = name.chars();
    if let (Some(c), None) = (chars.next(), chars.next()) {
        return single(c);
    }
    if let Some(number) = name.strip_prefix('F').and_then(|n| n.parse::<u16>().ok()) {
        return match number {
            1..=10 => Some(58 + number),
            11..=12 => Some(76 + number),
            13..=24 => Some(170 + number),
            _ => None,
        };
    }
    NAMED
        .iter()
        .find(|(known, _)| *known == name)
        .map(|(_, code)| *code)
}

/// Name of an input code, the reverse of [`code`].
pub fn name(wanted: u16) -> Option<String> {
    let letters = ('0'..='9').chain('A'..='Z').map(String::from);
    let functions = (1..=24).map(|number| format!("F{number}"));
    let named = NAMED.iter().map(|(name, _)| (*name).to_owned());
    letters
        .chain(functions)
        .chain(named)
        .find(|name| code(name) == Some(wanted))
}

pub const MUTE: u16 = 113;
pub const VOLUME_DOWN: u16 = 114;
pub const VOLUME_UP: u16 = 115;
pub const NEXT_TRACK: u16 = 163;
pub const PLAY_PAUSE: u16 = 164;
pub const PREVIOUS_TRACK: u16 = 165;

const HIGHEST_NAMED: u16 = 194;

/// Every code this module can produce, for declaring a virtual keyboard.
pub fn all_codes() -> impl Iterator<Item = u16> {
    // The range includes a few unnamed keys, which are never pressed.
    1..=HIGHEST_NAMED
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_codes() {
        for (name, expected) in [
            ("1", 2),
            ("0", 11),
            ("q", 16),
            ("A", 30),
            ("l", 38),
            ("z", 44),
            ("M", 50),
            ("F1", 59),
            ("F10", 68),
            ("F11", 87),
            ("F12", 88),
            ("F13", 183),
            ("F24", 194),
            ("ctrl", 29),
            ("Super", 125),
        ] {
            assert_eq!(code(name), Some(expected), "{name}");
        }
    }

    #[test]
    fn names_round_trip() {
        for wanted in all_codes() {
            if let Some(name) = name(wanted) {
                assert_eq!(code(&name), Some(wanted), "{name}");
            }
        }
        assert_eq!(name(29).as_deref(), Some("CTRL"));
        assert_eq!(name(MUTE), None);
    }

    #[test]
    fn unknown_names() {
        for name in ["", "F0", "F25", "FOO", "è", "+"] {
            assert_eq!(code(name), None, "{name}");
        }
    }
}
