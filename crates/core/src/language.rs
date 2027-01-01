//! The language of what the user reads: the one chosen in Omarchy. The log of
//! the service is always in English.

use std::{env, fs, path::PathBuf};

use crate::paths;

/// A message in the user's language, formatted like `format!`. Arguments that
/// are not plain names follow a semicolon.
#[macro_export]
macro_rules! say {
    ($english:literal, $italian:literal $(; $($argument:expr),+)?) => {
        if $crate::language::italian() {
            format!($italian $(, $($argument),+)?)
        } else {
            format!($english $(, $($argument),+)?)
        }
    };
}

/// Read every time, so that a change needs no restart. Messages are rare.
pub fn italian() -> bool {
    // The tests must not depend on the computer they run on.
    !cfg!(test)
        && file().is_some_and(|path| is_italian(&fs::read_to_string(path).unwrap_or_default()))
}

/// Where Omarchy keeps the code of the language; no file means English.
fn file() -> Option<PathBuf> {
    env::var_os("OMARCHY_LANGUAGE_FILE")
        .filter(|path| !path.is_empty())
        .map(PathBuf::from)
        .or_else(|| Some(paths::config_dir()?.join("omarchy/language")))
}

fn is_italian(code: &str) -> bool {
    code.trim().split('-').next() == Some("it")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_italian_is_italian() {
        assert!(is_italian("it\n") && is_italian("it-CH"));
        assert!(!is_italian("") && !is_italian("en") && !is_italian("ita"));
    }

    #[test]
    fn both_texts_take_the_same_arguments() {
        let name = "x";
        assert_eq!(say!("{name}: {}", "{}, {name}"; 1 + 1), "x: 2");
    }
}
