import QtQuick

Row {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property var battery: app.mouse ? app.mouse.battery : null
  readonly property bool plugged: battery ? battery.state === "charging" || battery.state === "full" : false
  readonly property bool low: battery ? battery.state === "discharging" && battery.percent <= 15 : false
  readonly property color tone: plugged ? theme.good : low ? theme.warning : theme.foreground
  spacing: 10

  Icon {
    visible: root.plugged
    anchors.verticalCenter: parent.verticalCenter
    name: "bolt"
    color: root.tone
  }
  Row {
    visible: root.battery !== null && root.battery !== undefined
    anchors.verticalCenter: parent.verticalCenter
    spacing: 3
    Repeater {
      model: 4
      Rectangle {
        required property int index
        width: 7
        height: 16
        radius: 2
        color: root.battery && root.battery.percent > index * 25 ? root.tone : root.theme.line
      }
    }
  }
  Label {
    anchors.verticalCenter: parent.verticalCenter
    theme: root.theme
    strong: true
    color: root.tone
    text: {
      if (!root.app.service.online) return "servizio fermo"
      if (!root.app.mouse) return "scollegato"
      if (!root.battery) return ""
      const percent = "circa " + root.battery.percent + "%"
      if (root.app.width < 560) return percent
      if (root.battery.state === "full") return "Carica completa"
      return percent + (root.battery.state === "charging" ? " in carica" : root.low ? " scarica" : "")
    }
  }
}
