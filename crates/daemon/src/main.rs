//! `unixlogicd`: the only process that talks to the mouse.

mod desktop;
mod keyboard;
mod server;
mod service;

use std::process::ExitCode;

fn main() -> ExitCode {
    match service::run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("Errore: {error}");
            ExitCode::FAILURE
        }
    }
}
