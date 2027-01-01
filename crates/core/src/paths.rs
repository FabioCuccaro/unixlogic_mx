//! Where the configuration and the service socket live.

use std::{env, path::PathBuf};

/// `~/.config`, honouring `XDG_CONFIG_HOME`.
pub(crate) fn config_dir() -> Option<PathBuf> {
    env::var_os("XDG_CONFIG_HOME")
        .filter(|dir| !dir.is_empty())
        .map(PathBuf::from)
        .or_else(|| Some(PathBuf::from(env::var_os("HOME")?).join(".config")))
}

/// The configuration file of the service.
pub fn config_file() -> Option<PathBuf> {
    Some(config_dir()?.join("unixlogic/config.toml"))
}

/// The service socket, in the user's private runtime directory.
pub fn socket() -> Option<PathBuf> {
    let base = env::var_os("XDG_RUNTIME_DIR").filter(|dir| !dir.is_empty())?;
    Some(PathBuf::from(base).join("unixlogic.sock"))
}
