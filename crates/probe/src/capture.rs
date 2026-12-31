//! Temporary capture of the thumb button, across sleep and reconnection.

use std::{
    sync::Arc,
    time::{Duration, Instant},
};

use async_channel::Receiver;
use async_io::Timer;
use futures::{
    StreamExt,
    future::{self, Either},
    pin_mut,
    stream::{self, BoxStream},
};
use hidpp::feature::{
    EmittingFeature,
    reprog_controls::{CidReportingChange, ControlId, ReprogControlsEvent, ReprogControlsFeature},
    unified_battery::{BatteryEvent, UnifiedBatteryFeature},
    wireless_device_status::{WirelessDeviceStatusEvent, WirelessDeviceStatusFeature},
};

use unixlogic_core::held::{Change, HeldButtons};
use unixlogic_hid::{BoxError, Session};

use crate::names;

const THUMB: ControlId = ControlId(0x00C3);
const BATTERY: u16 = 0x1004;
/// How often to look for the mouse while it is disconnected.
const RESCAN: Duration = Duration::from_secs(1);
const RESTORE_ATTEMPTS: u32 = 3;

enum Event {
    Stop,
    Lost,
    Buttons(ReprogControlsEvent),
    Battery(BatteryEvent),
    Connection(WirelessDeviceStatusEvent),
}

enum Outcome {
    Stopped,
    Disconnected,
}

/// Prints lines stamped with the seconds since the start.
struct Log(Instant);

impl Log {
    fn line(&self, text: &str) {
        println!("[{:9.3}] {text}", self.0.elapsed().as_secs_f64());
    }
}

/// Gives the button back to the mouse, also when dropped by an error or panic.
struct CaptureGuard {
    controls: Arc<ReprogControlsFeature>,
    armed: bool,
}

impl CaptureGuard {
    async fn capture(&mut self) -> Result<(), BoxError> {
        // Armed first: a request that times out may still have reached the mouse.
        self.armed = true;
        set_capture(&self.controls, true).await
    }

    async fn restore(&mut self) -> Result<(), BoxError> {
        let mut result = Ok(());
        for _ in 0..RESTORE_ATTEMPTS {
            result = set_capture(&self.controls, false).await;
            if result.is_ok() {
                self.armed = false;
                break;
            }
        }
        result
    }

    /// The connection is gone, so there is nobody to give the button back to.
    fn disarm(&mut self) {
        self.armed = false;
    }
}

impl Drop for CaptureGuard {
    fn drop(&mut self) {
        if self.armed && async_io::block_on(self.restore()).is_err() {
            eprintln!("Pulsante non restituito: spegni e riaccendi il mouse.");
        }
    }
}

/// Sets or clears the temporary capture and checks that the mouse took it.
/// The persistent capture bits are never marked valid, so never touched.
async fn set_capture(controls: &ReprogControlsFeature, on: bool) -> Result<(), BoxError> {
    let change = CidReportingChange {
        diverted: Some(on),
        raw_xy: Some(on),
        ..CidReportingChange::default()
    };
    controls.set_cid_reporting(THUMB, change).await?;
    let state = controls.get_cid_reporting(THUMB).await?;
    if state.diverted != on || state.raw_xy != on {
        return Err("il mouse non ha applicato la modifica".into());
    }
    Ok(())
}

pub async fn run(stop: Receiver<()>) -> Result<(), BoxError> {
    let log = Log(Instant::now());
    log.line("In attesa del mouse. Ctrl+C per uscire.");
    let mut last_error = String::new();
    loop {
        match connect().await {
            Ok(Some(session)) => {
                last_error.clear();
                match watch(&session, &stop, &log).await {
                    Ok(Outcome::Stopped) => return Ok(()),
                    Ok(Outcome::Disconnected) => log.line("Mouse scollegato, attendo che torni."),
                    Err(error) => log.line(&format!("Sessione interrotta: {error}")),
                }
            }
            Ok(None) => {}
            Err(error) => {
                let error = error.to_string();
                if error != last_error {
                    log.line(&format!("Mouse non pronto: {error}"));
                    last_error = error;
                }
            }
        }
        if stopped_within(&stop, RESCAN).await {
            log.line("Uscita senza mouse collegato: nessun pulsante da restituire ora.");
            return Ok(());
        }
    }
}

async fn connect() -> Result<Option<Session>, BoxError> {
    match unixlogic_hid::find_mouse()? {
        Some(node) => Session::open(&node).await.map(Some),
        None => Ok(None),
    }
}

async fn stopped_within(stop: &Receiver<()>, delay: Duration) -> bool {
    let signal = stop.recv();
    pin_mut!(signal);
    matches!(
        future::select(signal, Timer::after(delay)).await,
        Either::Left(_)
    )
}

async fn watch(session: &Session, stop: &Receiver<()>, log: &Log) -> Result<Outcome, BoxError> {
    let controls = session
        .feature::<ReprogControlsFeature>()
        .ok_or("funzione pulsanti assente")?;
    let battery = session.feature::<UnifiedBatteryFeature>();
    let connection = session.feature::<WirelessDeviceStatusFeature>();
    let battery_version = session.entry(BATTERY).map_or(0, |entry| entry.version);

    // Subscribed before the capture starts, so no event can slip through.
    let mut sources: Vec<BoxStream<'static, Event>> = vec![
        stop.clone().map(|()| Event::Stop).boxed(),
        session.lost.clone().map(|()| Event::Lost).boxed(),
        controls.listen().map(Event::Buttons).boxed(),
    ];
    if let Some(battery) = &battery {
        sources.push(battery.listen().map(Event::Battery).boxed());
    }
    if let Some(connection) = &connection {
        sources.push(connection.listen().map(Event::Connection).boxed());
    }
    let mut events = stream::select_all(sources);

    log.line("Mouse collegato.");
    if let Some(battery) = &battery {
        let info = battery.get_battery_info().await?;
        log.line(&format!(
            "Batteria (lettura): {}",
            names::battery(&info, battery_version)
        ));
    }

    let before = controls.get_cid_reporting(THUMB).await?;
    log.line(&format!(
        "Pollice prima della cattura: catturato {}, movimenti {}",
        before.diverted, before.raw_xy
    ));
    let mut guard = CaptureGuard {
        controls: Arc::clone(&controls),
        armed: false,
    };
    guard.capture().await?;
    log.line("Pollice catturato in modo temporaneo.");

    let mut gesture = Gesture::default();
    while let Some(event) = events.next().await {
        match event {
            Event::Stop => {
                guard.restore().await?;
                log.line("Pollice restituito al mouse (verificato rileggendo lo stato).");
                return Ok(Outcome::Stopped);
            }
            Event::Lost => {
                guard.disarm();
                gesture.apply(&[], log);
                return Ok(Outcome::Disconnected);
            }
            Event::Buttons(ReprogControlsEvent::DivertedButtons(cids)) => {
                gesture.apply(&cids.map(|cid| cid.0), log);
            }
            Event::Buttons(ReprogControlsEvent::DivertedRawMouseXy { dx, dy }) => {
                gesture.movement(dx, dy, log);
            }
            Event::Buttons(other) => log.line(&format!("Altro evento pulsanti: {other:?}")),
            Event::Battery(BatteryEvent::InfoUpdate(info)) => log.line(&format!(
                "Batteria (evento): {}",
                names::battery(&info, battery_version)
            )),
            Event::Battery(_) => {}
            Event::Connection(event) => {
                log.line(&format!("Connessione (evento): {event:?}"));
                let state = controls.get_cid_reporting(THUMB).await?;
                log.line(&format!(
                    "Il mouse {} la cattura; la riapplico.",
                    if state.diverted {
                        "ricorda ancora"
                    } else {
                        "ha dimenticato"
                    }
                ));
                guard.capture().await?;
            }
        }
    }
    Err("flusso degli eventi terminato".into())
}

/// Presses, releases and the movement between them.
#[derive(Default)]
struct Gesture {
    held: HeldButtons,
    started: Option<Instant>,
    total: (i32, i32),
    reports: u32,
}

impl Gesture {
    fn apply(&mut self, snapshot: &[u16], log: &Log) {
        for change in self.held.update(snapshot) {
            match change {
                Change::Pressed(cid) => {
                    self.started = Some(Instant::now());
                    self.total = (0, 0);
                    self.reports = 0;
                    log.line(&format!("PRESSIONE 0x{cid:04X} {}", names::button(cid)));
                }
                Change::Released(cid) => {
                    let held = self
                        .started
                        .take()
                        .map_or(0, |start| start.elapsed().as_millis());
                    log.line(&format!(
                        "RILASCIO  0x{cid:04X} {} dopo {held} ms, {} movimenti, totale dx {} dy {}",
                        names::button(cid),
                        self.reports,
                        self.total.0,
                        self.total.1
                    ));
                }
            }
        }
    }

    fn movement(&mut self, dx: i16, dy: i16, log: &Log) {
        self.total.0 += i32::from(dx);
        self.total.1 += i32::from(dy);
        self.reports += 1;
        let outside = if self.started.is_none() {
            " (senza pulsante premuto!)"
        } else {
            ""
        };
        log.line(&format!("  movimento dx {dx:>5} dy {dy:>5}{outside}"));
    }
}
