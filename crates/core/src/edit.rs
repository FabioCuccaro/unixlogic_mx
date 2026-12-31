//! Small changes to the configuration file that keep its comments and layout.

use toml_edit::{DocumentMut, Item, TableLike, Value};

use crate::protocol::Wheel;

/// SmartShift threshold that never frees the wheel.
pub const SMARTSHIFT_NEVER: u8 = 255;

/// Sets the speed for the profile in force.
pub fn set_dpi(text: &str, profile: Option<&str>, value: u16) -> Result<String, String> {
    let mut document = parse(text)?;
    set(
        &mut document,
        profile,
        "pointer",
        "dpi",
        i64::from(value).into(),
    )?;
    Ok(document.to_string())
}

/// Sets how the wheel turns. `threshold` is used for SmartShift when the file
/// does not already name one.
pub fn set_wheel(
    text: &str,
    profile: Option<&str>,
    mode: Wheel,
    threshold: u8,
) -> Result<String, String> {
    let mut document = parse(text)?;
    let word = if mode == Wheel::Free {
        "free"
    } else {
        "ratchet"
    };
    set(&mut document, profile, "wheel", "mode", word.into())?;
    match mode {
        Wheel::Free => {}
        Wheel::Ratchet => set(
            &mut document,
            profile,
            "wheel",
            "smartshift",
            i64::from(SMARTSHIFT_NEVER).into(),
        )?,
        Wheel::Smartshift => set(
            &mut document,
            profile,
            "wheel",
            "smartshift",
            i64::from(threshold).into(),
        )?,
    }
    Ok(document.to_string())
}

fn parse(text: &str) -> Result<DocumentMut, String> {
    text.parse()
        .map_err(|error: toml_edit::TomlError| error.to_string().trim_end().to_owned())
}

/// Writes one value: in the profile if it already overrides that key,
/// otherwise in the base settings.
fn set(
    document: &mut DocumentMut,
    profile: Option<&str>,
    section: &str,
    key: &str,
    value: Value,
) -> Result<(), String> {
    let overridden = profile.and_then(|name| {
        document
            .get_mut("profiles")?
            .as_table_like_mut()?
            .get_mut(name)?
            .as_table_like_mut()?
            .get_mut(section)?
            .as_table_like_mut()
            .filter(|table| table.contains_key(key))
    });
    // Looked up again: the borrow above cannot outlive a missing override.
    let table: &mut dyn TableLike = if overridden.is_some() {
        document["profiles"][profile.unwrap_or_default()][section].as_table_like_mut()
    } else {
        document
            .entry(section)
            .or_insert_with(toml_edit::table)
            .as_table_like_mut()
    }
    .ok_or_else(|| format!("[{section}] non è una sezione"))?;

    if let Some(old) = table.get_mut(key).and_then(Item::as_value_mut) {
        // Keeps a comment on the same line.
        let decor = old.decor().clone();
        *old = value;
        *old.decor_mut() = decor;
    } else {
        table.insert(key, Item::Value(value));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        config::{Config, EXAMPLE},
        model::MX_MASTER_3S,
    };

    #[test]
    fn keeps_everything_else() {
        let text = "# mine\n[pointer]\ndpi = 1000 # slow\n\n[wheel]\ninvert = true\n";
        assert_eq!(
            set_dpi(text, None, 1600).unwrap(),
            text.replace("1000", "1600")
        );
    }

    #[test]
    fn fills_the_example_and_an_empty_file() {
        for text in [EXAMPLE, ""] {
            let text = set_dpi(text, None, 1600).unwrap();
            let text = set_wheel(&text, None, Wheel::Ratchet, 10).unwrap();
            let config = Config::parse(&text, &MX_MASTER_3S).unwrap();
            assert_eq!(config.pointer.dpi, Some(1600));
            assert_eq!(config.wheel.smartshift, Some(SMARTSHIFT_NEVER));
        }
        assert!(
            set_dpi(EXAMPLE, None, 1600)
                .unwrap()
                .contains("# dpi = 1000")
        );
    }

    #[test]
    fn changes_the_profile_only_where_it_overrides() {
        let text = "[pointer]\ndpi = 1000\n[profiles.web]\napps = [\"x\"]\npointer.dpi = 800\n";
        let changed = set_dpi(text, Some("web"), 1600).unwrap();
        assert!(
            changed.contains("dpi = 1000") && changed.contains("pointer.dpi = 1600"),
            "{changed}"
        );

        let changed = set_wheel(text, Some("web"), Wheel::Free, 10).unwrap();
        let config = Config::parse(&changed, &MX_MASTER_3S).unwrap();
        assert!(config.wheel.mode.is_some() && config.profiles["web"].wheel.mode.is_none());
    }

    #[test]
    fn refuses_a_broken_file() {
        assert!(set_dpi("[pointer", None, 1600).is_err());
    }
}
