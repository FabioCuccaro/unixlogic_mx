//! The main loop: mouse events in, actions out.

use std::{
    fs, io,
    path::{Path, PathBuf},
    time::Duration,
};

use async_channel::{Receiver, Sender};
use async_io::Timer;
use futures::{
    StreamExt,
    future::{self, Either},
    stream::{self, BoxStream},
};
use unixlogic_core::{
    action::Action,
    battery::Alerts,
    config::{ButtonConfig, Config, Settings},
    edit,
    engine::{Engine, Step},
    model::{MX_MASTER_3S, Model},
    paths,
    protocol::{self, Battery, DpiRange, MouseStatus, Request, Response, Status, Wheel},
    say,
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
/// Used when the mouse does not tell its own.
const DEFAULT_SMARTSHIFT: u8 = 10;

enum Control {
    Stop,
    Call(Call),
    /// The class of the window that got the focus.
    Focus(String),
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
    dpi_range: Option<DpiRange>,
    wheel: Option<Wheel>,
    smartshift: u8,
    host: Option<u8>,
    /// The wheel mode may differ from `wheel`.
    wheel_changed: bool,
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
    alerts: Alerts,
    /// Class of the focused window.
    app: String,
    watchers: Vec<Sender<Response>>,
    /// The last status sent to the watchers.
    published: Status,
}

pub fn run() -> Result<(), BoxError> {
    let (stop, stopped) = async_channel::bounded(1);
    ctrlc::set_handler(move || {
        // Full means a stop is already pending.
        let _ = stop.try_send(());
    })?;
    let server = Server::start(paths::socket().ok_or("XDG_RUNTIME_DIR is not set")?)?;
    let keyboard = Keyboard::new().map_err(|error| {
        format!("/dev/uinput: {error}. The udev rule in packaging/udev is needed")
    })?;
    let mut service = Service {
        config_path: paths::config_file().ok_or("HOME is not set")?,
        config: Config::default(),
        config_error: None,
        refused: Vec::new(),
        engine: Engine::default(),
        keyboard,
        originals: Originals::default(),
        connected: None,
        alerts: Alerts::default(),
        app: String::new(),
        watchers: Vec::new(),
        published: Status::default(),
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
        let mut control = stream::select_all([
            stopped.map(|()| Control::Stop).boxed(),
            calls.map(Control::Call).boxed(),
            desktop::watch_focus().map(Control::Focus).boxed(),
        ]);
        let mut last_error = String::new();
        println!("Service started.");
        loop {
            if self.connected.is_none() {
                match self.connect().await {
                    Ok(()) => last_error.clear(),
                    Err(error) => {
                        let error = error.to_string();
                        if error != last_error {
                            eprintln!("Mouse not ready: {error}");
                            last_error = error;
                        }
                    }
                }
            }
            // Waits for held buttons: a gesture that changes workspace also
            // changes the focused window before the button is released.
            if self.engine.idle() {
                self.follow_app();
                if self.connected.as_ref().is_some_and(|mouse| mouse.pending) {
                    self.apply().await;
                }
                self.read_wheel().await;
                self.publish();
            }
            match next(&mut control, self.connected.as_mut()).await {
                Next::Control(Control::Stop) => break,
                Next::Control(Control::Call(call)) => {
                    let watch = call.request == Request::Watch;
                    let response = self.answer(call.request).await;
                    // The client may be gone already.
                    if call.reply.try_send(response).is_ok() && watch {
                        self.watchers.retain(|watcher| !watcher.is_closed());
                        self.watchers.push(call.reply);
                    }
                }
                Next::Control(Control::Focus(app)) => self.app = app,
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
        let dpi_range = mouse.dpi_range().await?;
        let smartshift = mouse.default_smartshift().await?;
        let host = mouse.host().await?;
        println!("{} connected.", mouse.model.name);
        self.connected = Some(Connected {
            mouse,
            events,
            battery,
            dpi: None,
            dpi_range,
            wheel: None,
            smartshift: smartshift.unwrap_or(DEFAULT_SMARTSHIFT),
            host,
            wheel_changed: true,
            pending: true,
        });
        if let Some(battery) = battery {
            self.check_battery(battery);
        }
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
                connected.wheel_changed = true;
                connected.pending = false;
            }
            Err(error) => {
                eprintln!("The mouse does not answer, trying again: {error}");
                connected.pending = true;
            }
        }
    }

    /// Switches to the profile of the focused window.
    fn follow_app(&mut self) {
        let settings = self.config.resolve(Some(&self.app), self.model());
        if settings == *self.engine.settings() {
            return;
        }
        self.engine.set_settings(settings);
        if let Some(connected) = &mut self.connected {
            connected.pending = true;
        }
    }

    async fn read_wheel(&mut self) {
        let Some(connected) = self.connected.as_mut().filter(|mouse| mouse.wheel_changed) else {
            return;
        };
        // Only shown to the user, so a failure waits for the next change.
        connected.wheel_changed = false;
        if let Ok(wheel) = connected.mouse.wheel().await {
            connected.wheel = wheel;
        }
    }

    /// Sends the status to the watchers if it changed. Never waits: a watcher
    /// that left too many unread is dropped, which closes its connection.
    fn publish(&mut self) {
        let status = self.status();
        if status == self.published {
            return;
        }
        self.published = status.clone();
        self.watchers
            .retain(|watcher| watcher.try_send(Response::Status(status.clone())).is_ok());
    }

    fn check_battery(&mut self, battery: Battery) {
        if let Some(alert) = self.alerts.update(battery)
            && let Err(error) = desktop::notify_battery(alert, battery.percent)
        {
            eprintln!("Notification not sent: {error}");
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
                self.check_battery(battery);
                Vec::new()
            }
            MouseEvent::WheelSwitched => {
                if let Some(connected) = &mut self.connected {
                    connected.wheel_changed = true;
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
                println!("Mouse disconnected.");
                self.connected = None;
                self.engine.release_all()
            }
        };
        self.execute(steps);
    }

    fn execute(&mut self, steps: Vec<Step>) {
        for step in steps {
            if let Err(error) = self.run(&step) {
                eprintln!("Action failed: {error}");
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
        let result = match request {
            Request::Status | Request::Watch => return Response::Status(self.status()),
            Request::Config => {
                return self.config_data().unwrap_or_else(|message| {
                    eprintln!("{message}");
                    Response::Error { message }
                });
            }
            Request::Reload => self.load_config(),
            Request::Set {
                profile,
                path,
                value,
            } => self.set_entry(profile.as_deref(), &path, value.as_ref()),
            Request::SetDpi { value } => self.check_dpi(value).and_then(|()| {
                self.edit_config(|text, profile, _| edit::set_dpi(text, profile, value))
            }),
            Request::SetWheel { mode } => self.edit_config(|text, profile, threshold| {
                edit::set_wheel(text, profile, mode, threshold)
            }),
        };
        if let Err(message) = result {
            eprintln!("{message}");
            return Response::Error { message };
        }
        // Buttons held across a change end their action here.
        let steps = self.engine.release_all();
        self.execute(steps);
        self.follow_app();
        self.apply().await;
        if self.refused.is_empty() {
            Response::Done
        } else {
            Response::Error {
                message: self.refused.join("\n"),
            }
        }
    }

    /// Refuses a speed the mouse does not have before it reaches the file.
    fn check_dpi(&self, value: u16) -> Result<(), String> {
        let range = self.connected.as_ref().and_then(|mouse| mouse.dpi_range);
        match range {
            Some(range) if !range.contains(value) => Err(say!(
                "{value} DPI is not available: from {} to {}, in steps of {}",
                "{value} DPI non disponibile: da {} a {}, a passi di {}";
                range.min, range.max, range.step
            )),
            _ => Ok(()),
        }
    }

    fn set_entry(
        &mut self,
        profile: Option<&str>,
        path: &[String],
        value: Option<&toml::Value>,
    ) -> Result<(), String> {
        if path.iter().eq(["pointer", "dpi"])
            && let Some(dpi) = value.and_then(toml::Value::as_integer)
        {
            // Out of range numbers are left to the check of the whole file.
            u16::try_from(dpi).map_or(Ok(()), |dpi| self.check_dpi(dpi))?;
        }
        self.edit_config(|text, _, _| edit::set_entry(text, profile, path, value))
    }

    fn named(&self, error: impl std::fmt::Display) -> String {
        format!("{}: {error}", self.config_path.display())
    }

    /// The text of the file, empty if there is none yet.
    fn config_text(&self) -> Result<String, String> {
        match fs::read_to_string(&self.config_path) {
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(String::new()),
            text => text.map_err(|error| self.named(error)),
        }
    }

    fn config_data(&self) -> Result<Response, String> {
        let config = self
            .config_text()?
            .parse()
            .map_err(|error: toml::de::Error| self.named(error.to_string().trim_end()))?;
        Ok(Response::Config {
            file: self.config_path.display().to_string(),
            config,
        })
    }

    /// Changes the file, unless the result would not be valid, and loads it.
    fn edit_config(
        &mut self,
        change: impl Fn(&str, Option<&str>, u8) -> Result<String, String>,
    ) -> Result<(), String> {
        let threshold = self
            .connected
            .as_ref()
            .map_or(DEFAULT_SMARTSHIFT, |connected| connected.smartshift);
        let profile = self.engine.settings().profile.clone();
        let text = change(&self.config_text()?, profile.as_deref(), threshold)
            .map_err(|error| self.named(error))?;
        Config::parse(&text, self.model()).map_err(|error| self.named(error))?;
        replace(&self.config_path, &text).map_err(|error| self.named(error))?;
        self.load_config()
    }

    fn status(&self) -> Status {
        let refused = (!self.refused.is_empty()).then(|| self.refused.join("\n"));
        let settings = self.engine.settings();
        let mut controls: Vec<protocol::Control> = self
            .model()
            .buttons
            .iter()
            .map(|button| protocol::Control {
                key: button.key.to_owned(),
                action: match settings.buttons.get(&button.cid) {
                    None => Action::Default.to_string(),
                    Some(ButtonConfig::Single(action)) => action.to_string(),
                    Some(ButtonConfig::Gestures(_)) => "gestures".to_owned(),
                },
            })
            .collect();
        let wheel = &settings.thumbwheel;
        controls.push(protocol::Control {
            key: "thumbwheel".to_owned(),
            action: if wheel.captured() {
                let name = |action: &Option<Action>| {
                    action.as_ref().unwrap_or(&Action::Nothing).to_string()
                };
                format!("{} / {}", name(&wheel.left), name(&wheel.right))
            } else {
                Action::Default.to_string()
            },
        });
        Status {
            mouse: self.connected.as_ref().map(|connected| MouseStatus {
                model: connected.mouse.model.name.to_owned(),
                battery: connected.battery,
                dpi: connected.dpi,
                dpi_range: connected.dpi_range,
                wheel: connected.wheel,
                host: connected.host,
            }),
            profile: settings.profile.clone(),
            config_error: self.config_error.clone().or(refused),
            controls,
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
            println!("Service stopped, no mouse connected.");
            return;
        };
        for _ in 0..RESTORE_ATTEMPTS {
            let result = connected
                .mouse
                .apply(&Settings::default(), &mut self.originals)
                .await;
            if result.is_ok() {
                println!("Service stopped, mouse restored.");
                return;
            }
        }
        eprintln!("Mouse not restored: turn it off and on again.");
    }
}

/// Writes the whole file or nothing, following a link to the real file.
fn replace(path: &Path, text: &str) -> io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let path = fs::canonicalize(path).unwrap_or_else(|_| path.to_owned());
    let temporary = path.with_extension("toml.new");
    fs::write(&temporary, text)?;
    fs::rename(temporary, path)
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
