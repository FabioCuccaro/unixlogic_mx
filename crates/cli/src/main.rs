//! `unixlogicctl`: talks to the service from a terminal.

use std::{
    env, fs,
    io::{self, BufRead, BufReader, Write},
    os::unix::net::UnixStream,
    path::{Path, PathBuf},
    process::ExitCode,
};

use unixlogic_core::{
    config::{self, Config},
    model::MX_MASTER_3S,
    paths,
    protocol::{Charge, Request, Response, Status},
    say,
};

fn usage() -> String {
    say!(
        "\
Usage: unixlogicctl <command>

  status [--json]   mouse, battery, DPI and any errors
  dpi VALUE         changes the speed and saves it
  wheel MODE        ratchet, smartshift or free, and saves it
  reload            reads the configuration again
  check [file]      checks the configuration without applying it
  init              writes an example configuration, if there is none",
        "\
Uso: unixlogicctl <comando>

  status [--json]   mouse, batteria, DPI ed eventuali errori
  dpi VALORE        cambia la velocità e la salva
  wheel MODO        ratchet (scatti), smartshift o free (libera), e lo salva
  reload            rilegge la configurazione
  check [file]      controlla la configurazione senza applicarla
  init              crea una configurazione di esempio, se non esiste"
    )
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    let result = match args.as_slice() {
        ["status"] => status(false),
        ["status", "--json"] => status(true),
        ["dpi", value] => dpi(value),
        ["wheel", mode] => mode
            .parse()
            .and_then(|mode| call(Request::SetWheel { mode }).map(drop)),
        ["reload"] => reload(),
        ["check"] => config_file().and_then(|path| check(&path)),
        ["check", file] => check(Path::new(file)),
        ["init"] => init(),
        _ => {
            eprintln!("{}", usage());
            return ExitCode::from(2);
        }
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("{}: {error}", say!("Error", "Errore"));
            ExitCode::FAILURE
        }
    }
}

fn config_file() -> Result<PathBuf, String> {
    paths::config_file().ok_or_else(|| say!("HOME is not set", "HOME non impostata"))
}

/// Sends one request and returns the answer.
fn call(request: Request) -> Result<Response, String> {
    let path = paths::socket().ok_or_else(|| {
        say!(
            "XDG_RUNTIME_DIR is not set",
            "XDG_RUNTIME_DIR non impostata"
        )
    })?;
    let mut stream = UnixStream::connect(path).map_err(|_| {
        say!(
            "the service does not answer. Start it with: systemctl --user start unixlogicd",
            "il servizio non risponde. Avvialo con: systemctl --user start unixlogicd"
        )
    })?;
    let exchange = || -> io::Result<Response> {
        let mut line = serde_json::to_string(&request)?;
        line.push('\n');
        stream.write_all(line.as_bytes())?;
        let mut answer = String::new();
        BufReader::new(stream).read_line(&mut answer)?;
        Ok(serde_json::from_str(&answer)?)
    };
    match exchange().map_err(|error| error.to_string())? {
        Response::Error { message } => Err(message),
        response => Ok(response),
    }
}

fn status(json: bool) -> Result<(), String> {
    let Response::Status(status) = call(Request::Status)? else {
        return Err(say!(
            "unexpected answer from the service",
            "risposta inattesa dal servizio"
        ));
    };
    if json {
        println!(
            "{}",
            serde_json::to_string(&status).map_err(|error| error.to_string())?
        );
    } else {
        print!("{}", describe(&status));
    }
    Ok(())
}

fn describe(status: &Status) -> String {
    let mut text = match &status.mouse {
        None => say!("Mouse: disconnected\n", "Mouse: scollegato\n"),
        Some(mouse) => {
            let battery = mouse.battery.map_or_else(
                || say!("unknown", "sconosciuta"),
                |battery| {
                    let state = match battery.state {
                        Charge::Discharging => String::new(),
                        Charge::Charging => say!(", charging", ", in carica"),
                        Charge::Full => say!(", fully charged", ", carica completa"),
                        Charge::Error => say!(", charging error", ", errore di carica"),
                    };
                    format!("{}%{state}", battery.percent)
                },
            );
            let dpi = mouse
                .dpi
                .map_or_else(|| say!("unknown", "sconosciuti"), |dpi| dpi.to_string());
            say!("Mouse: {}\nBattery: {battery}\nDPI: {dpi}\n", "Mouse: {}\nBatteria: {battery}\nDPI: {dpi}\n"; mouse.model)
        }
    };
    text += &say!("Profile: {}\n", "Profilo: {}\n"; status.profile.as_deref().unwrap_or("base"));
    if let Some(error) = &status.config_error {
        text += &say!("Configuration: {error}\n", "Configurazione: {error}\n");
    }
    text
}

fn dpi(value: &str) -> Result<(), String> {
    let value = value.parse().map_err(|_| {
        say!(
            "\"{value}\" is not a valid number",
            "\"{value}\" non è un numero valido"
        )
    })?;
    call(Request::SetDpi { value }).map(drop)
}

fn reload() -> Result<(), String> {
    call(Request::Reload)?;
    println!(
        "{}",
        say!("Configuration reloaded.", "Configurazione ricaricata.")
    );
    Ok(())
}

fn check(path: &Path) -> Result<(), String> {
    let text = fs::read_to_string(path).map_err(|error| format!("{}: {error}", path.display()))?;
    Config::parse(&text, &MX_MASTER_3S).map_err(|error| format!("{}: {error}", path.display()))?;
    println!(
        "{}",
        say!("The configuration is valid.", "Configurazione valida.")
    );
    Ok(())
}

fn init() -> Result<(), String> {
    let path = config_file()?;
    let write = || -> io::Result<()> {
        if let Some(dir) = path.parent() {
            fs::create_dir_all(dir)?;
        }
        // Fails if the file exists: never overwrite the user's settings.
        fs::File::create_new(&path)?.write_all(config::example().as_bytes())
    };
    write().map_err(|error| match error.kind() {
        io::ErrorKind::AlreadyExists => say!("{} already exists", "{} esiste già"; path.display()),
        _ => format!("{}: {error}", path.display()),
    })?;
    println!("{}", say!("Created {}", "Creata {}"; path.display()));
    Ok(())
}
