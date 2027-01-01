//! The local socket used by the command line and, later, by the interface.

use std::{
    fs::{self, Permissions},
    io::{self, BufRead, BufReader, Read, Write},
    net::Shutdown,
    os::unix::{
        fs::PermissionsExt,
        net::{UnixListener, UnixStream},
    },
    path::{Path, PathBuf},
    sync::{Mutex, mpsc},
    thread,
};

use async_channel::{Receiver, Sender};
use unixlogic_core::{
    protocol::{Request, Response},
    say,
};

/// Longest request accepted, newline included.
const MAX_LINE: u64 = 4096;

/// A request and where its answer goes.
pub struct Call {
    pub request: Request,
    /// Kept open by the service for a [`Request::Watch`].
    pub reply: mpsc::Sender<Response>,
}

/// Removes the socket when the service ends.
pub struct Server {
    path: PathBuf,
    pub calls: Receiver<Call>,
}

impl Server {
    pub fn start(path: PathBuf) -> io::Result<Self> {
        let listener = bind(&path)?;
        let (sender, calls) = async_channel::unbounded();
        thread::spawn(move || {
            for stream in listener.incoming().flatten() {
                let sender = sender.clone();
                // A client that hangs up early is not an error.
                thread::spawn(move || serve(&stream, &sender));
            }
        });
        Ok(Self { path, calls })
    }
}

impl Drop for Server {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.path);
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

fn serve(stream: &UnixStream, calls: &Sender<Call>) -> io::Result<()> {
    let mut reader = BufReader::new(stream);
    // Status updates and answers share the connection, one line at a time.
    let writer = Mutex::new(stream);
    let send = |response: &Response| -> io::Result<()> {
        let mut text = serde_json::to_string(response)?;
        text.push('\n');
        let mut stream = writer.lock().map_err(|_| io::ErrorKind::Other)?;
        stream.write_all(text.as_bytes())
    };
    let send = &send;
    thread::scope(|scope| {
        loop {
            let mut line = String::new();
            if (&mut reader).take(MAX_LINE).read_line(&mut line)? == 0 {
                // Ends the watching threads, whose next write fails.
                return stream.shutdown(Shutdown::Both);
            }
            let (first, more) = answer(&line, calls);
            send(&first)?;
            if let Some(updates) = more {
                scope.spawn(move || updates.iter().try_for_each(|update| send(&update)));
            }
            if !line.ends_with('\n') {
                return stream.shutdown(Shutdown::Both);
            }
        }
    })
}

/// The answer to a line and, for a watch, the updates that follow it.
fn answer(line: &str, calls: &Sender<Call>) -> (Response, Option<mpsc::Receiver<Response>>) {
    let error = |message: String| (Response::Error { message }, None);
    let request = match serde_json::from_str(line) {
        Ok(request) => request,
        Err(cause) => {
            return error(say!(
                "invalid request: {cause}",
                "richiesta non valida: {cause}"
            ));
        }
    };
    let (reply, responses) = mpsc::channel();
    let watch = request == Request::Watch;
    if calls.send_blocking(Call { request, reply }).is_ok()
        && let Ok(first) = responses.recv()
    {
        return (first, watch.then_some(responses));
    }
    error(say!(
        "the service is stopping",
        "il servizio si sta fermando"
    ))
}

#[cfg(test)]
mod tests {
    use unixlogic_core::protocol::Status;

    use super::*;

    #[test]
    fn answers_over_a_private_socket() {
        let path = std::env::temp_dir().join(format!("unixlogic-test-{}.sock", std::process::id()));
        let server = Server::start(path.clone()).unwrap();
        assert_eq!(
            fs::metadata(&path).unwrap().permissions().mode() & 0o777,
            0o600
        );
        assert!(
            Server::start(path.clone()).is_err(),
            "only one service at a time"
        );

        let calls = server.calls.clone();
        thread::spawn(move || {
            while let Ok(call) = calls.recv_blocking() {
                call.reply.send(Response::Done).unwrap();
                if call.request == Request::Watch {
                    let update = Response::Status(Status::default());
                    call.reply.send(update).unwrap();
                }
            }
        });
        let mut stream = UnixStream::connect(&path).unwrap();
        stream
            .write_all(b"nonsense\n{\"command\":\"reload\"}\n")
            .unwrap();
        let mut lines = BufReader::new(stream).lines();
        assert!(
            lines
                .next()
                .unwrap()
                .unwrap()
                .contains("\"result\":\"error\"")
        );
        let done = "{\"result\":\"done\"}";
        assert_eq!(lines.next().unwrap().unwrap(), done);

        let mut stream = UnixStream::connect(&path).unwrap();
        stream.write_all(b"{\"command\":\"watch\"}\n").unwrap();
        let mut lines = BufReader::new(stream).lines();
        assert_eq!(lines.next().unwrap().unwrap(), done);
        assert!(
            lines
                .next()
                .unwrap()
                .unwrap()
                .contains("\"result\":\"status\"")
        );

        drop(server);
        assert!(!path.exists());
    }
}
