import QtQuick
import QtQuick.Window
import "../ui"

// The window with made-up data:
// QML_XHR_ALLOW_FILE_READ=1 qml6 app/preview/Preview.qml
Window {
  id: window
  width: 1280
  height: 800
  visible: true
  title: "UnixLogic MX (made-up data)"
  Words { id: words; language: Qt.locale().name.startsWith("it") ? "it" : "en" }
  Main {
    id: main
    objectName: "main"
    anchors.fill: parent
    focus: true
    service: FakeService { objectName: "service" }
    drawing: words.read("../ui/mouse.svg")
    words: words.strings
    theme: Theme { objectName: "theme" }
    applications: [{ app: "org.telegram.desktop", name: "Telegram" }, { app: "chromium", name: "Chromium" }, { app: "com.mitchellh.ghostty", name: "" }]
  }
}
