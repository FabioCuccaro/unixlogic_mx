//! The local socket used by the command line and, later, by the interface.

use std::{
    fs::{self, Permissions},
    io::{self, BufRead, BufReader, Write},
    net::Shutdown,
    os::unix::{
        fs::PermissionsExt,
        net::{UnixListener, UnixStream},
    },
    path::{Path, PathBuf},
    sync::{
        Arc, Mutex,
        atomic::{AtomicUsize, Ordering},
    },
    thread,
    time::{Duration, Instant},
};

use async_channel::{Receiver, Sender};
use unixlogic_core::{
    protocol::{Request, Response},
    say,
};

/// Longest request accepted, newline included.
const MAX_LINE: usize = 4096;
/// Connections served at once. Each takes a thread, two while it watches.
const MAX_CLIENTS: usize = 32;
/// Connections that may watch. Only these may stay idle, and they are fewer
/// than the clients so that there is always room for a command.
const MAX_WATCHERS: usize = 16;
/// Updates a watching client may leave unread before it is disconnected.
const MAX_UPDATES: usize = 16;
/// Time to send a whole request, and to take a whole answer.
const PATIENCE: Duration = Duration::from_millis(if cfg!(test) { 300 } else { 5000 });
/// Pause after a connection that could not be accepted.
const ACCEPT_RETRY: Duration = Duration::from_millis(100);

/// A request and where its answer goes.
pub struct Call {
    pub request: Request,
    /// Kept open by the service for a [`Request::Watch`]. Has a limit: the
    /// service never waits for a client, and drops one that does not keep up.
    pub reply: Sender<Response>,
}

/// Removes the socket when the service ends.
pub struct Server {
    path: PathBuf,
    pub calls: Receiver<Call>,
}

impl Server {
    pub fn start(path: PathBuf) -> io::Result<Self> {
        let listener = bind(&path)?;
        // A client waits for its answer, so it has one call here at most.
        let (sender, calls) = async_channel::bounded(MAX_CLIENTS);
        thread::spawn(move || accept(&listener, &sender));
        Ok(Self { path, calls })
    }
}

impl Drop for Server {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.path);
    }
}

/// A place among a limited number, given back when dropped.
struct Seat(Arc<AtomicUsize>);

impl Seat {
    fn take(taken: &Arc<AtomicUsize>, limit: usize) -> Option<Self> {
        taken
            .try_update(Ordering::AcqRel, Ordering::Acquire, |count| {
                (count < limit).then_some(count + 1)
            })
            .ok()?;
        Some(Self(Arc::clone(taken)))
    }
}

impl Drop for Seat {
    fn drop(&mut self) {
        self.0.fetch_sub(1, Ordering::AcqRel);
    }
}

fn accept(listener: &UnixListener, calls: &Sender<Call>) {
    let clients = Arc::new(AtomicUsize::new(0));
    let watchers = Arc::new(AtomicUsize::new(0));
    for stream in listener.incoming() {
        let Ok(stream) = stream else {
            // Out of file descriptors, for example: trying at once would spin.
            thread::sleep(ACCEPT_RETRY);
            continue;
        };
        let Some(seat) = Seat::take(&clients, MAX_CLIENTS) else {
            // Fits in the empty buffer of a new connection, so it never waits.
            let _ = send(&stream, &too_many());
            continue;
        };
        let (calls, watchers) = (calls.clone(), Arc::clone(&watchers));
        // Without a thread to spare, the connection is closed.
        let _ = thread::Builder::new().spawn(move || {
            let _seat = seat;
            // A client that hangs up early is not an error.
            let _ = serve(&stream, &calls, &watchers);
        });
    }
}

fn too_many() -> Response {
    Response::Error {
        message: say!(
            "too many programs are connected to the service",
            "troppi programmi collegati al servizio"
        ),
    }
}

fn bind(path: &Path) -> io::Result<UnixListener> {
    if UnixStream::connect(path).is_ok() {
        return Err(io::Error::new(
            io::ErrorKind::AddrInUse,
            "unixlogicd is already running",
        ));
    }
    // Nobody answers: a leftover from a service that was killed.
    match fs::remove_file(path) {
        Err(error) if error.kind() != io::ErrorKind::NotFound => return Err(error),
        _ => {}
    }
    let listener = UnixListener::bind(path)?;
    fs::set_permissions(path, Permissions::from_mode(0o600))?;
    Ok(listener)
}

fn serve(stream: &UnixStream, calls: &Sender<Call>, watchers: &Arc<AtomicUsize>) -> io::Result<()> {
    let mut reader = BufReader::new(stream);
    // Status updates and answers share the connection, one line at a time.
    let writer = Mutex::new(stream);
    let send = |response: &Response| -> io::Result<()> {
        let stream = writer.lock().map_err(|_| io::ErrorKind::Other)?;
        send(&stream, response)
    };
    let send = &send;
    let mut updates: Option<Receiver<Response>> = None;
    thread::scope(|scope| {
        let mut talk = || -> io::Result<()> {
            loop {
                // Only a client that watches has a reason to stay silent.
                let silence = updates.is_none().then_some(PATIENCE);
                let line = read_line(&mut reader, silence)?;
                if line.is_empty() {
                    return Ok(());
                }
                let request = match parse(&line) {
                    Ok(request) => request,
                    Err(response) => {
                        send(&response)?;
                        if line.ends_with(b"\n") {
                            continue;
                        }
                        return Ok(());
                    }
                };
                // One watch per connection: more would only repeat it.
                if request != Request::Watch || updates.is_some() {
                    let request = match request {
                        Request::Watch => Request::Status,
                        other => other,
                    };
                    send(&answer(request, calls).0)?;
                } else if let Some(seat) = Seat::take(watchers, MAX_WATCHERS) {
                    let (first, more) = answer(request, calls);
                    send(&first)?;
                    updates = Some(more.clone());
                    thread::Builder::new().spawn_scoped(scope, move || {
                        let _seat = seat;
                        while let Ok(update) = more.recv_blocking() {
                            if send(&update).is_err() {
                                break;
                            }
                        }
                        // Too slow, or the service dropped it: the client
                        // finds out now and may connect again.
                        let _ = stream.shutdown(Shutdown::Both);
                    })?;
                } else {
                    send(&too_many())?;
                }
                if !line.ends_with(b"\n") {
                    return Ok(());
                }
            }
        };
        let result = talk();
        // Ends the watching thread at once, without waiting for an update.
        if let Some(updates) = &updates {
            updates.close();
        }
        let _ = stream.shutdown(Shutdown::Both);
        result
    })
}

/// What is left until `deadline`, as a timeout for the socket.
fn left(deadline: Instant) -> io::Result<Option<Duration>> {
    let left = deadline.saturating_duration_since(Instant::now());
    if left.is_zero() {
        return Err(io::ErrorKind::TimedOut.into());
    }
    Ok(Some(left))
}

/// One request, empty when the client hung up. Waits `silence` for it to
/// start, or forever, and then `PATIENCE` for the whole of it, however slowly
/// it comes.
fn read_line(
    reader: &mut BufReader<&UnixStream>,
    silence: Option<Duration>,
) -> io::Result<Vec<u8>> {
    let stream: &UnixStream = reader.get_ref();
    let mut line = Vec::new();
    let mut deadline = None;
    stream.set_read_timeout(silence)?;
    loop {
        let bytes = reader.fill_buf()?;
        let bytes = &bytes[..bytes.len().min(MAX_LINE - line.len())];
        let end = bytes.iter().position(|byte| *byte == b'\n');
        let taken = end.map_or(bytes.len(), |end| end + 1);
        line.extend_from_slice(&bytes[..taken]);
        reader.consume(taken);
        if taken == 0 || end.is_some() || line.len() == MAX_LINE {
            return Ok(line);
        }
        let deadline = *deadline.get_or_insert_with(|| Instant::now() + PATIENCE);
        reader.get_ref().set_read_timeout(left(deadline)?)?;
    }
}

/// Writes one line, giving up after `PATIENCE` however slowly it is read.
fn send(mut stream: &UnixStream, response: &Response) -> io::Result<()> {
    let mut text = serde_json::to_string(response)?;
    text.push('\n');
    let mut rest = text.as_bytes();
    let deadline = Instant::now() + PATIENCE;
    while !rest.is_empty() {
        stream.set_write_timeout(left(deadline)?)?;
        match stream.write(rest)? {
            0 => return Err(io::ErrorKind::WriteZero.into()),
            written => rest = &rest[written..],
        }
    }
    Ok(())
}

fn parse(line: &[u8]) -> Result<Request, Response> {
    serde_json::from_slice(line).map_err(|cause| Response::Error {
        message: say!("invalid request: {cause}", "richiesta non valida: {cause}"),
    })
}

/// The answer to a request and, for a watch, the updates that follow it.
fn answer(request: Request, calls: &Sender<Call>) -> (Response, Receiver<Response>) {
    let (reply, responses) = async_channel::bounded(MAX_UPDATES);
    let first = calls
        .send_blocking(Call { request, reply })
        .ok()
        .and_then(|()| responses.recv_blocking().ok())
        .unwrap_or_else(|| Response::Error {
            message: say!("the service is stopping", "il servizio si sta fermando"),
        });
    (first, responses)
}

#[cfg(test)]
mod tests {
    use unixlogic_core::protocol::Status;

    use super::*;

    const DONE: &str = "{\"result\":\"done\"}";

    /// A server with a service that answers "done" and keeps the watchers.
    fn start(name: &str) -> (Server, Arc<Mutex<Vec<Sender<Response>>>>) {
        let file = format!("unixlogic-test-{}-{name}.sock", std::process::id());
        let server = Server::start(std::env::temp_dir().join(file)).unwrap();
        let watchers = Arc::new(Mutex::new(Vec::new()));
        let (calls, kept) = (server.calls.clone(), Arc::clone(&watchers));
        thread::spawn(move || {
            while let Ok(call) = calls.recv_blocking() {
                let _ = call.reply.try_send(Response::Done);
                if call.request == Request::Watch {
                    kept.lock().unwrap().push(call.reply);
                }
            }
        });
        (server, watchers)
    }

    struct Client(BufReader<UnixStream>);

    impl Client {
        fn new(server: &Server) -> Self {
            let stream = UnixStream::connect(&server.path).unwrap();
            // A test that would wait forever fails instead.
            let limit = Some(Duration::from_secs(10));
            stream.set_read_timeout(limit).unwrap();
            stream.set_write_timeout(limit).unwrap();
            Self(BufReader::new(stream))
        }
        fn write(&mut self, text: &str) -> io::Result<()> {
            self.0.get_mut().write_all(text.as_bytes())
        }
        /// The next line, empty when the server hung up.
        fn read(&mut self) -> String {
            let mut line = String::new();
            self.0.read_line(&mut line).unwrap();
            line.trim_end().to_owned()
        }
        fn ask(&mut self, command: &str) -> String {
            self.write(&format!("{{\"command\":\"{command}\"}}\n"))
                .unwrap();
            self.read()
        }
    }

    #[test]
    fn answers_over_a_private_socket() {
        let (server, watchers) = start("answers");
        let path = server.path.clone();
        assert_eq!(
            fs::metadata(&path).unwrap().permissions().mode() & 0o777,
            0o600
        );
        assert!(
            Server::start(path.clone()).is_err(),
            "only one service at a time"
        );

        let mut client = Client::new(&server);
        client.write("nonsense\n").unwrap();
        assert!(client.read().contains("\"result\":\"error\""));
        assert_eq!(client.ask("reload"), DONE);

        let mut client = Client::new(&server);
        assert_eq!(client.ask("watch"), DONE);
        // A client that watches may stay silent, and then ask again.
        thread::sleep(PATIENCE * 2);
        assert_eq!(client.ask("reload"), DONE);
        // The watcher is there by now: the calls are answered in order.
        watchers.lock().unwrap()[0]
            .try_send(Response::Status(Status::default()))
            .unwrap();
        assert!(client.read().contains("\"result\":\"status\""));

        drop(server);
        assert!(!path.exists());
    }

    #[test]
    fn hangs_up_on_silent_slow_and_endless_requests() {
        let (server, _) = start("slow");
        assert_eq!(Client::new(&server).read(), "");

        let mut slow = Client::new(&server);
        let start = Instant::now();
        // Each byte comes in time, the whole line does not.
        while slow.write(" ").is_ok() {
            assert!(start.elapsed() < PATIENCE * 10, "still connected");
            thread::sleep(PATIENCE / 10);
        }

        let mut endless = Client::new(&server);
        endless.write(&" ".repeat(MAX_LINE)).unwrap();
        assert!(endless.read().contains("\"result\":\"error\""));
        assert_eq!(endless.read(), "");
    }

    #[test]
    fn watchers_leave_room_for_commands() {
        let (server, _) = start("room");
        let mut watching: Vec<Client> = (0..MAX_WATCHERS)
            .map(|_| {
                let mut client = Client::new(&server);
                assert_eq!(client.ask("watch"), DONE);
                client
            })
            .collect();
        let mut late = Client::new(&server);
        assert!(late.ask("watch").contains("\"result\":\"error\""));
        assert_eq!(late.ask("reload"), DONE);

        // The place is free again without waiting for an update.
        watching.pop();
        thread::sleep(PATIENCE / 3);
        assert_eq!(late.ask("watch"), DONE);
    }

    #[test]
    fn refuses_clients_over_the_limit() {
        let (server, _) = start("limit");
        let silent: Vec<Client> = (0..MAX_CLIENTS).map(|_| Client::new(&server)).collect();
        let mut late = Client::new(&server);
        assert!(late.read().contains("\"result\":\"error\""));
        assert_eq!(late.read(), "");

        // The silent ones lose their place.
        thread::sleep(PATIENCE * 2);
        assert_eq!(Client::new(&server).ask("reload"), DONE);
        drop(silent);
    }

    #[test]
    fn drops_a_watcher_that_does_not_read() {
        let (server, watchers) = start("unread");
        let mut client = Client::new(&server);
        assert_eq!(client.ask("watch"), DONE);
        assert_eq!(client.ask("reload"), DONE);
        let watcher = watchers.lock().unwrap().pop().unwrap();
        let update = Response::Error {
            message: "x".repeat(10_000),
        };
        // Fills the socket, then the queue, and never waits.
        let start = Instant::now();
        while watcher.try_send(update.clone()).is_ok() {
            assert!(start.elapsed() < PATIENCE * 10, "never full");
            thread::sleep(Duration::from_millis(1));
        }
        drop(watcher);
        // What was sent is still there, then the connection ends.
        let mut rest = Vec::new();
        thread::sleep(PATIENCE * 2);
        io::Read::read_to_end(&mut client.0, &mut rest).unwrap();
        assert_eq!(Client::new(&server).ask("reload"), DONE);
    }
}
