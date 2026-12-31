import QtQuick
import Quickshell
import Quickshell.Io
import "ui"

// The settings window. Runs as its own process: quickshell -p app
ShellRoot {
  FloatingWindow {
    id: window
    title: "UnixLogic MX"
    implicitWidth: 1280
    implicitHeight: 800
    minimumSize: Qt.size(420, 400)
    color: main.theme.background
    // Closing the window ends the process.
    onClosed: Qt.quit()

    FileView {
      id: file
      path: Qt.resolvedUrl("ui/mouse.svg")
      blockLoading: true
    }
    OpenApps { id: openApps }
    Main {
      id: main
      anchors.fill: parent
      service: Service {}
      theme: ThemeFile {}
      drawing: file.text()
      applications: openApps.list
    }
  }
}
