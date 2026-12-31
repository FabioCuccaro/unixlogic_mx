//! Everything that depends on Hyprland or Omarchy.

use std::{
    io,
    process::{Command, Stdio},
    thread,
};

use unixlogic_core::action::Workspace;

pub fn focus_workspace(workspace: Workspace) -> io::Result<()> {
    // Relative to the monitor and including empty ones, like Omarchy's own
    // touchpad gestures.
    let target = match workspace {
        Workspace::Previous => "r-1".to_owned(),
        Workspace::Next => "r+1".to_owned(),
        Workspace::Number(number) => number.to_string(),
    };
    let call = format!("hl.dsp.focus({{ workspace = \"{target}\" }})");
    spawn(Command::new("hyprctl").args(["dispatch", &call]))
}

pub fn open_menu(page: Option<&str>) -> io::Result<()> {
    spawn(Command::new("omarchy-menu").args(["toggle", page.unwrap_or("root")]))
}

pub fn run_shell(command: &str) -> io::Result<()> {
    spawn(Command::new("sh").args(["-c", command]))
}

/// Starts a program without waiting for it.
fn spawn(command: &mut Command) -> io::Result<()> {
    let mut child = command
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .spawn()
        .map_err(|error| {
            let program = command.get_program().display();
            io::Error::new(error.kind(), format!("{program}: {error}"))
        })?;
    // Collects the exit status, so finished programs do not pile up.
    thread::spawn(move || child.wait());
    Ok(())
}
