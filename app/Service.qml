import QtQuick
import Quickshell
import Quickshell.Io

// The link with unixlogicd, the only program that talks to the mouse.
QtObject {
  id: root

  property bool online: false
  property var status: null
  property var config: ({})
  property string file: ""
  property string failure: ""

  // `profile` is empty for the base settings; an undefined value removes the entry.
  function set(profile, path, value) {
    failure = ""
    send({
      command: "set",
      profile: profile || null,
      path: path,
      value: value === undefined ? null : value
    })
    send({ command: "config" })
  }

  function reload() {
    failure = ""
    send({ command: "reload" })
    send({ command: "config" })
  }

  function restart() { Quickshell.execDetached(["systemctl", "--user", "restart", "unixlogicd"]) }
  function openFile() { Quickshell.execDetached(["xdg-open", file]) }

  function send(request) {
    if (!link.connected) return
    link.write(JSON.stringify(request) + "\n")
    link.flush()
  }

  function receive(line) {
    let message
    try { message = JSON.parse(line) } catch (error) { return }
    if (message.result === "status") {
      status = message
      online = true
      // The bar or the command line may have changed the file.
      send({ command: "config" })
    } else if (message.result === "config") {
      config = message.config
      file = message.file
    } else if (message.result === "error") {
      failure = String(message.message || "").slice(0, 400)
    }
  }

  property Socket link: Socket {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/unixlogic.sock"
    connected: true
    parser: SplitParser { onRead: line => root.receive(line) }
    onConnectionStateChanged: {
      if (connected) {
        root.send({ command: "watch" })
        root.send({ command: "config" })
      } else {
        root.online = false
      }
    }
  }

  // Runs only while the service is away.
  property Timer retry: Timer {
    interval: 3000
    repeat: true
    running: !root.link.connected
    onTriggered: root.link.connected = true
  }
}
