//! `unixlogic-probe`: checks on a real MX Master 3S what the protocol notes say.

mod buttons;
mod capture;
mod info;
mod names;
mod session;

use std::{env, error::Error, process::ExitCode};

use session::Session;

type BoxError = Box<dyn Error + Send + Sync>;

const USAGE: &str = "\
Uso: unixlogic-probe <comando>

  info      legge funzioni, pulsanti, batteria, carica, DPI e rotelle (sola lettura)
  capture   cattura il pollice in modo temporaneo e stampa gli eventi, fino a Ctrl+C";

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    let result = match args.as_slice() {
        ["info"] => async_io::block_on(run_info()),
        ["capture"] => run_capture(),
        _ => {
            eprintln!("{USAGE}");
            return ExitCode::from(2);
        }
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("Errore: {error}");
            ExitCode::FAILURE
        }
    }
}

async fn run_info() -> Result<(), BoxError> {
    let node = unixlogic_hid::find_mouse()?.ok_or("MX Master 3S non trovato via Bluetooth")?;
    let session = Session::open(&node).await?;
    println!("Mouse trovato su {}", node.dev_path.display());
    info::print(&session).await
}

fn run_capture() -> Result<(), BoxError> {
    let (stop, stop_events) = async_channel::bounded(1);
    // Also covers SIGTERM and SIGHUP, so closing the terminal restores the button.
    ctrlc::set_handler(move || {
        // Full means a stop is already pending.
        let _ = stop.try_send(());
    })?;
    async_io::block_on(capture::run(stop_events))
}
