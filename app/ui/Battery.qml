import QtQuick

Row {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property var battery: app.mouse ? app.mouse.battery : null
  readonly property color tone: app.plugged ? theme.good : app.low ? theme.warning : theme.foreground
  spacing: 10

  Ring {
    visible: root.battery !== null && root.battery !== undefined
    anchors.verticalCenter: parent.verticalCenter
    width: 32
    height: 32
    thickness: 4
    theme: root.theme
    color: root.tone
    share: root.battery ? root.battery.percent / 100 : 0
    Icon { visible: root.app.plugged; anchors.centerIn: parent; scale: 0.7; name: "bolt"; color: root.tone }
  }
  Label {
    anchors.verticalCenter: parent.verticalCenter
    theme: root.theme
    strong: true
    color: root.tone
    text: {
      if (!root.app.service.online) return root.app.t("battery.stopped")
      if (!root.app.mouse) return root.app.t("battery.away")
      if (!root.battery) return ""
      const percent = root.app.t("battery.level").arg(root.battery.percent)
      if (root.app.width < 560) return percent
      if (root.battery.state === "full") return root.app.t("battery.full")
      if (root.battery.state === "charging") return root.app.t("battery.level.charging").arg(root.battery.percent)
      return root.app.low ? root.app.t("battery.level.low").arg(root.battery.percent) : percent
    }
  }
}
