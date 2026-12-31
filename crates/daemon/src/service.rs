//! The main loop: mouse events in, actions out.

use std::{fs, io, path::PathBuf, time::Duration};

use async_channel::Receiver;
use async_io::Timer;
use futures::{
    StreamExt,
    future::{self, Either},
    stream::{self, BoxStream},
};
use unixlogic_core::{
    action::Action,
    config::{Config, Settings},
    engine::{Engine, Step},
    model::{MX_MASTER_3S, Model},
    paths,
    protocol::{Battery, MouseStatus, Request, Response, Status},
};
use unixlogic_hid::{BoxError, Mouse, MouseEvent, Originals, find_mouse};

use crate::{
    desktop,
    keyboard::Keyboard,
    server::{Call, Server},
};

/// How often to look for the mouse while it is away, or to try again after it
/// did not answer. Never used while it works: then everything is an event.
const RETRY: Duration = Duration::from_secs(1);
const RESTORE_ATTEMPTS: u32 = 3;

enum Control {
    Stop,
    Call(Call),
}

enum Next {
    Control(Control),
    Mouse(MouseEvent),
    Retry,
}

struct Connected {
    mouse: Mouse,
    events: BoxStream<'static, MouseEvent>,
    battery: Option<Battery>,
    dpi: Option<u16>,
    /// The settings did not reach the mouse yet.
    pending: bool,
}

struct Service {
    config_path: PathBuf,
    config: Config,
    config_error: Option<String>,
    /// Valid settings that this mouse cannot take.
    refused: Vec<String>,
    engine: Engine,
    keyboard: Keyboard,
    originals: Originals,
    connected: Option<Connected>,
}

pub fn run() -> Result<(), BoxError> {
    let (stop, stopped) = async_channel::bounded(1);
    ctrlc::set_handler(move || {
        // Full means a stop is already pending.
        let _ = stop.try_send(());
    })?;
    let server = Server::start(paths::socket().ok_or("XDG_RUNTIME_DIR non impostata")?)?;
    let keyboard = Keyboard::new()
        .map_err(|error| format!("/dev/uinput: {error}. Serve la regola udev in packaging/udev"))?;
    let mut service = Service {
        config_path: paths::config_file().ok_or("HOME non impostata")?,
        config: Config::default(),
        config_error: None,
        refused: Vec::new(),
        engine: Engine::default(),
        keyboard,
        originals: Originals::default(),
        connected: None,
    };
    // A wrong file must not stop the service: it starts without changes.
    if let Err(error) = service.load_config() {
        eprintln!("{error}");
    }
    async_io::block_on(service.serve(stopped, server.calls.clone()));
    Ok(())
}

impl Service {
    async fn serve(&mut self, stopped: Receiver<()>, calls: Receiver<Call>) {
        let mut control = stream::select(
            stopped.map(|()| Control::Stop).boxed(),
            calls.map(Control::Call).boxed(),
        );
        let mut last_error = String::new();
        println!("Servizio avviato.");
        loop {
            if self.connected.is_none() {
                match self.connect().await {
                    Ok(()) => last_error.clear(),
                    Err(error) => {
                        let error = error.to_string();
                        if error != last_error {
                            eprintln!("Mouse non pronto: {error}");
                            last_error = error;
                        }
                    }
                }
            }
            if self.connected.as_ref().is_some_and(|mouse| mouse.pending) {
                self.apply().await;
            }
            match next(&mut control, self.connected.as_mut()).await {
                Next::Control(Control::Stop) => break,
                Next::Control(Control::Call(call)) => {
                    let response = self.answer(call.request).await;
                    // The client may be gone already.
                    let _ = call.reply.send(response);
                }
                Next::Mouse(event) => self.handle(event),
                Next::Retry => {}
            }
        }
        self.stop().await;
    }

    async fn connect(&mut self) -> Result<(), BoxError> {
        let Some(node) = find_mouse()? else {
            return Ok(());
        };
        let mouse = Mouse::open(&node).await?;
        // Before anything is captured, so no event is missed.
        let events = mouse.events();
        let battery = mouse.battery().await?;
        println!("{} collegato.", mouse.model.name);
        self.connected = Some(Connected {
            mouse,
            events,
            battery,
            dpi: None,
            pending: true,
        });
        Ok(())
    }

    /// Sends the settings in force to the mouse; on failure they stay pending.
    async fn apply(&mut self) {
        let Some(connected) = &mut self.connected else {
            return;
        };
        let mouse = &connected.mouse;
        let result = async {
            let refused = mouse
                .apply(self.engine.settings(), &mut self.originals)
                .await?;
            Ok::<_, BoxError>((refused, mouse.dpi().await?))
        };
        match result.await {
            Ok((refused, dpi)) => {
                for message in &refused {
                    eprintln!("{message}");
                }
                self.refused = refused;
                connected.dpi = dpi;
                connected.pending = false;
            }
            Err(error) => {
                eprintln!("Il mouse non risponde, riprovo: {error}");
                connected.pending = true;
            }
        }
    }

    fn handle(&mut self, event: MouseEvent) {
        let steps = match event {
            MouseEvent::Buttons(cids) => self.engine.buttons(&cids),
            MouseEvent::Movement { dx, dy } => self.engine.movement(dx, dy),
            MouseEvent::Rotation(rotation) => self.engine.thumbwheel(rotation),
            MouseEvent::Battery(battery) => {
                if let Some(connected) = &mut self.connected {
                    connected.battery = Some(battery);
                }
                Vec::new()
            }
            MouseEvent::Restarted => {
                if let Some(connected) = &mut self.connected {
                    connected.pending = true;
                }
                self.engine.release_all()
            }
            MouseEvent::Lost => {
                println!("Mouse scollegato.");
                self.connected = None;
                self.engine.release_all()
            }
        };
        self.execute(steps);
    }

    fn execute(&mut self, steps: Vec<Step>) {
        for step in steps {
            if let Err(error) = self.run(&step) {
                eprintln!("Azione non riuscita: {error}");
            }
        }
    }

    fn run(&mut self, step: &Step) -> io::Result<()> {
        match step {
            Step::Press(Action::Keys(codes)) => self.keyboard.press(codes),
            Step::Release(Action::Keys(codes)) => self.keyboard.release(codes),
            Step::Tap(Action::Keys(codes)) => {
                self.keyboard.press(codes)?;
                self.keyboard.release(codes)
            }
            // The other actions start with the press and have nothing to end.
            Step::Release(_) => Ok(()),
            Step::Press(action) | Step::Tap(action) => match action {
                Action::Command(command) => desktop::run_shell(command),
                Action::Workspace(workspace) => desktop::focus_workspace(*workspace),
                Action::Menu(page) => desktop::open_menu(page.as_deref()),
                Action::Default | Action::Nothing | Action::Keys(_) => Ok(()),
            },
        }
    }

    async fn answer(&mut self, request: Request) -> Response {
        match request {
            Request::Status => Response::Status(self.status()),
            Request::Reload => {
                if let Err(message) = self.load_config() {
                    eprintln!("{message}");
                    return Response::Error { message };
                }
                self.apply().await;
                println!("Configurazione ricaricata.");
                if self.refused.is_empty() {
                    Response::Done
                } else {
                    Response::Error {
                        message: self.refused.join("\n"),
                    }
                }
            }
        }
    }

    fn status(&self) -> Status {
        let refused = (!self.refused.is_empty()).then(|| self.refused.join("\n"));
        Status {
            mouse: self.connected.as_ref().map(|connected| MouseStatus {
                model: connected.mouse.model.name.to_owned(),
                battery: connected.battery,
                dpi: connected.dpi,
            }),
            profile: self.engine.settings().profile.clone(),
            config_error: self.config_error.clone().or(refused),
        }
    }

    fn model(&self) -> &'static Model {
        self.connected
            .as_ref()
            .map_or(&MX_MASTER_3S, |connected| connected.mouse.model)
    }

    /// Reads the file again. After an error the previous settings stay.
    fn load_config(&mut self) -> Result<(), String> {
        let path = self.config_path.display();
        let parsed = match fs::read_to_string(&self.config_path) {
            Ok(text) => {
                Config::parse(&text, self.model()).map_err(|error| format!("{path}: {error}"))
            }
            // No file yet: the mouse stays as it is.
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Config::default()),
            Err(error) => Err(format!("{path}: {error}")),
        };
        match parsed {
            Ok(config) => {
                self.config = config;
                self.config_error = None;
                // The profile of the focused window arrives with phase 3.
                self.engine
                    .set_settings(self.config.resolve(None, self.model()));
                Ok(())
            }
            Err(error) => {
                self.config_error = Some(error.clone());
                Err(error)
            }
        }
    }

    /// Leaves the mouse as it was found.
    async fn stop(&mut self) {
        let steps = self.engine.release_all();
        self.execute(steps);
        let Some(connected) = &self.connected else {
            println!("Servizio fermato, mouse non collegato.");
            return;
        };
        for _ in 0..RESTORE_ATTEMPTS {
            let result = connected
                .mouse
                .apply(&Settings::default(), &mut self.originals)
                .await;
            if result.is_ok() {
                println!("Servizio fermato, mouse ripristinato.");
                return;
            }
        }
        eprintln!("Mouse non ripristinato: spegnilo e riaccendilo.");
    }
}

/// Waits for the next thing to do. Both streams keep what is not taken.
async fn next(
    control: &mut (impl futures::Stream<Item = Control> + Unpin),
    connected: Option<&mut Connected>,
) -> Next {
    let pending = connected.as_ref().is_none_or(|mouse| mouse.pending);
    let mouse = async {
        match connected {
            Some(connected) => connected.events.next().await.unwrap_or(MouseEvent::Lost),
            None => future::pending().await,
        }
    };
    let retry = async {
        if pending {
            Timer::after(RETRY).await;
        } else {
            future::pending::<()>().await;
        }
    };
    let mouse = std::pin::pin!(mouse);
    let retry = std::pin::pin!(retry);
    let others = future::select(mouse, retry);
    match future::select(control.next(), others).await {
        // Neither stream ends before the service does.
        Either::Left((control, _)) => Next::Control(control.unwrap_or(Control::Stop)),
        Either::Right((Either::Left((event, _)), _)) => Next::Mouse(event),
        Either::Right((Either::Right(_), _)) => Next::Retry,
    }
}
