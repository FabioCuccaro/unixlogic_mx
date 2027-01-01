import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "ui"
import "ui/Actions.js" as Actions

// The settings window, which the Omarchy shell loads as a panel of the plugin
// and drops when it closes. It shares the process of the bar: never Qt.quit().
Item {
  id: root

  // Set by the shell.
  property var shell: null
  property var manifest: null

  property bool opened: false

  // The payload may name the button to select: {"control":"thumb"}.
  function open(payload) {
    let request = null
    try { request = JSON.parse(payload || "{}") } catch (error) {}
    if (request && Actions.CONTROLS.some(control => control === request.control)) {
      main.page = "buttons"
      main.selected = request.control
    }
    if (opened) remap.restart()
    opened = true
  }
  function close() { opened = false }

  // Opening again brings a window left on another workspace to this one.
  Timer { id: remap; interval: 50 }

  FloatingWindow {
    id: window
    visible: root.opened && !remap.running
    title: "UnixLogic MX"
    implicitWidth: 1280
    implicitHeight: 800
    minimumSize: Qt.size(420, 400)
    color: main.theme.background
    // Closed from the window itself; the shell then drops this item.
    onClosed: {
      root.opened = false
      if (root.shell && root.manifest) root.shell.hide(root.manifest.id)
    }

    FileView {
      id: file
      path: Qt.resolvedUrl("ui/mouse.svg")
      blockLoading: true
    }
    OpenApps { id: openApps }
    Commons.Translations { id: translations; directory: Qt.resolvedUrl("i18n") }
    Main {
      id: main
      anchors.fill: parent
      focus: true
      service: Service {}
      theme: ThemeFile {}
      drawing: file.text()
      words: translations.strings
      applications: openApps.list
    }
  }
}
