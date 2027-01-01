import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Shows what unixlogicd reports and sends it the few changes the panel offers.
// The service is the only one that talks to the mouse.
BarWidget {
  id: root
  moduleName: "io.github.fabiocuccaro.unixlogic-mx"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Off only to look at a made-up `status` without the service.
  property bool live: true
  property bool online: false
  property var status: null
  property string failure: ""
  property bool popupOpen: false
  // The plugin comes without the service, which is a package of its own.
  property bool installed: true

  readonly property var mouse: online && status && status.mouse ? status.mouse : null
  readonly property var battery: mouse && mouse.battery ? mouse.battery : null
  readonly property bool charging: battery !== null && battery.state === "charging"
  readonly property bool full: battery !== null && battery.state === "full"
  readonly property bool low: battery !== null && battery.state === "discharging" && battery.percent <= 15
  // One word for everything the bar and the panel tell apart.
  readonly property string condition: !online ? "error"
    : !mouse ? "missing"
    : charging ? "charging"
    : full ? "full"
    : low ? "low" : "battery"

  property color green: Commons.Color.accent
  readonly property color tone: condition === "charging" || condition === "full" ? green
    : condition === "low" ? Commons.Color.warning
    : condition === "error" ? Commons.Color.urgent
    : root.bar ? root.bar.barForeground : Commons.Color.foreground

  readonly property bool opened: popupOpen
  function open() { popupOpen = true }
  function close() { popupOpen = false }

  // The settings window is the panel of this plugin: the shell loads it.
  function openWindow(control) {
    popupOpen = false
    if (bar && bar.shell) bar.shell.summon(moduleName, JSON.stringify(control ? { control: control } : {}))
  }

  function send(request) {
    failure = ""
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
    } else if (message.result === "error") {
      failure = String(message.message || "").slice(0, 400)
    }
  }

  function describe(control) {
    const action = String(control.action).slice(0, 120)
    if (action === "default") return strings.t("default." + control.key)
    const pair = control.key === "thumbwheel" ? action.split(" / ") : []
    if (pair.length === 2) return strings.t("action.pair").arg(name(pair[0])).arg(name(pair[1]))
    return name(action)
  }

  function name(action) {
    const colon = action.indexOf(":")
    if (colon < 0) return strings.t("action." + action)
    const kind = action.slice(0, colon)
    const value = action.slice(colon + 1)
    if (kind === "key") return value
    return strings.t(kind === "menu" ? "action.menu-page" : "action." + kind).arg(value)
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Socket {
    id: link
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/unixlogic.sock"
    connected: root.live
    parser: SplitParser { onRead: line => root.receive(line) }
    onConnectionStateChanged: {
      if (connected) {
        root.installed = true
        root.send({ command: "watch" })
      }
      else if (root.live) root.online = false
    }
  }

  Process {
    id: restart
    command: ["systemctl", "--user", "restart", "unixlogicd"]
    // 5: systemd knows no unit with this name.
    onExited: code => {
      root.installed = code !== 5
      if (!root.installed) root.popupOpen = true
    }
  }

  // Runs only while the service is away.
  Timer {
    interval: 3000
    repeat: true
    running: root.live && !link.connected
    onTriggered: link.connected = true
  }

  // The shell's palette has no green, so it is read from the theme itself.
  FileView {
    id: palette
    path: Commons.Color.currentThemePath + "/colors.toml"
    onLoaded: {
      const found = text().match(/^green\s*=\s*"(#[0-9a-fA-F]{6})"/m)
      root.green = found ? found[1] : Commons.Color.accent
    }
  }

  Connections {
    target: Commons.Color
    function onAccentChanged() { palette.reload() }
    function onBackgroundChanged() { palette.reload() }
  }

  // Charging and low are never told by the colour alone.
  readonly property string mark: charging || full ? "󱐋" : low ? "󰀦" : ""

  // The same component as the computer's battery, for the same size and gaps.
  // On a vertical bar both show the icon alone: there is no room for a text.
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    foreground: root.tone
    dimmed: root.condition === "missing"
    readonly property bool away: root.condition === "error" || root.condition === "missing"
    text: vertical && away ? "󰍾" : "󰍽"
    labelText: {
      if (vertical) return ""
      if (away) return strings.t("bar." + root.condition)
      const parts = []
      if (root.battery) parts.push(strings.t("percent").arg(root.battery.percent))
      if (root.mark) parts.push(root.mark)
      return parts.join(" ")
    }
    // Not every text has a percentage, and arg() warns when there is no place for it.
    tooltipText: strings.t("tooltip." + (root.battery || root.condition === "error" ? root.condition : "missing"))
      .replace("%1", root.battery ? root.battery.percent : "")
    onPressed: function(mouseButton) {
      if (root.condition === "error" && !root.popupOpen) {
        restart.running = true
      } else {
        root.popupOpen = !root.popupOpen
      }
    }
  }

  Text {
    visible: button.vertical && root.mark !== ""
    anchors { left: button.horizontalCenter; leftMargin: button.visualIconSize / 2; verticalCenter: button.verticalCenter }
    text: root.mark
    color: root.tone
    font.family: button.fontFamily
    font.pixelSize: Math.round(button.fontSize * 0.6)
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(400))
    contentHeight: popup.fittedContentHeight(panel.implicitHeight)

    Flickable {
      anchors.fill: parent
      clip: true
      contentHeight: panel.implicitHeight
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      MousePanel {
        id: panel
        width: parent.width
        // The full panel needs about 685 units, edges included.
        compact: popup.availableCardHeight > 0 && popup.availableCardHeight < Style.space(690)
        widget: root
        strings: strings
      }
    }
  }
}
