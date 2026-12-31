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
  title: "UnixLogic MX (dati di prova)"
  Component.onCompleted: {
    const request = new XMLHttpRequest()
    request.onreadystatechange = () => {
      if (request.readyState === XMLHttpRequest.DONE) main.drawing = request.responseText
    }
    request.open("GET", Qt.resolvedUrl("../ui/mouse.svg"))
    request.send()
  }
  Main {
    id: main
    objectName: "main"
    anchors.fill: parent
    focus: true
    service: FakeService { objectName: "service" }
    theme: Theme { objectName: "theme" }
    applications: [{ app: "org.telegram.desktop", name: "Telegram" }, { app: "chromium", name: "Chromium" }, { app: "com.mitchellh.ghostty", name: "" }]
  }
}
