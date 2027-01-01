//! Everything that depends on Hyprland or Omarchy.

use std::{
    env,
    io::{self, BufRead, BufReader},
    os::unix::net::UnixStream,
    path::PathBuf,
    process::{Command, Stdio},
    thread,
    time::Duration,
};

use async_channel::{Receiver, Sender};
use unixlogic_core::{action::Workspace, battery::Alert, say};

/// Pause before looking for Hyprland again after losing it.
const RECONNECT: Duration = Duration::from_secs(2);

/// The class of the focused window, now and at every change; empty when no
/// window has the focus.
pub fn watch_focus() -> Receiver<String> {
    let (sender, classes) = async_channel::unbounded();
    thread::spawn(move || {
        while !sender.is_closed() {
            if let Err(error) = follow_focus(&sender) {
                eprintln!("Cannot read the focused window: {error}");
            }
            thread::sleep(RECONNECT);
        }
    });
    classes
}

fn follow_focus(sender: &Sender<String>) -> io::Result<()> {
    let variable =
        |name| env::var_os(name).ok_or_else(|| io::Error::other(format!("{name} is not set")));
    let path = PathBuf::from(variable("XDG_RUNTIME_DIR")?)
        .join("hypr")
        .join(variable("HYPRLAND_INSTANCE_SIGNATURE")?)
        .join(".socket2.sock");
    // Connected before asking, so a change in between is not lost.
    let events = BufReader::new(UnixStream::connect(path)?);
    let output = Command::new("hyprctl")
        .args(["-j", "activewindow"])
        .output()?;
    let window: serde_json::Value = serde_json::from_slice(&output.stdout).unwrap_or_default();
    let class = window["class"].as_str().unwrap_or_default();
    let _ = sender.send_blocking(class.to_owned());
    // Titles may hold any bytes, so lines are not required to be UTF-8.
    for line in events.split(b'\n') {
        if let Some(class) = focused_class(&String::from_utf8_lossy(&line?)) {
            let _ = sender.send_blocking(class.to_owned());
        }
    }
    Ok(())
}

/// Reads `activewindow>>class,title`.
fn focused_class(event: &str) -> Option<&str> {
    let (class, _title) = event.strip_prefix("activewindow>>")?.split_once(',')?;
    Some(class)
}

pub fn notify_battery(alert: Alert, percent: u8) -> io::Result<()> {
    let (urgency, title, text) = match alert {
        Alert::Low => (
            "critical",
            say!("Mouse battery low", "Batteria del mouse scarica"),
            say!(
                "About {percent}% left: connect the charging cable.",
                "È circa al {percent}%: collega il cavo di ricarica."
            ),
        ),
        Alert::Full => (
            "normal",
            say!("Mouse charged", "Mouse carico"),
            say!(
                "You can disconnect the charging cable.",
                "Puoi scollegare il cavo di ricarica."
            ),
        ),
    };
    spawn(Command::new("notify-send").args(["-a", "UnixLogic MX", "-u", urgency, &title, &text]))
}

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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_focused_class() {
        assert_eq!(focused_class("activewindow>>foot,a, b"), Some("foot"));
        assert_eq!(focused_class("activewindow>>,"), Some(""));
        assert_eq!(focused_class("activewindowv2>>55a9"), None);
        assert_eq!(focused_class("workspace>>3"), None);
    }
}
