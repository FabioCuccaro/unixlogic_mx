import QtQuick

// The mouse, whether it is connected and how much charge it has.
Surface {
  id: root
  required property var app
  readonly property var mouse: app.mouse
  readonly property var battery: mouse && mouse.battery ? mouse.battery : null
  readonly property color tone: !battery ? theme.quiet : app.plugged ? theme.good : app.low ? theme.warning : theme.foreground
  // The ring goes under the words when the card is high enough.
  readonly property bool high: height >= (width < 440 ? 200 : 250)
  theme: app.theme
  color: theme.tint(battery && (app.plugged || app.low) ? tone : theme.accent)

  MouseDrawing {
    id: drawing
    theme: root.theme
    svg: root.app.drawing
    name: root.app.t("drawing")
    width: Math.min(root.width * 0.45, (root.height - 32) * 0.75)
    height: implicitHeight
    x: 20
    y: (root.height - height) / 2
  }
  Column {
    id: words
    x: drawing.x + drawing.width + 20
    y: root.high ? (root.height - height - ring.height - 16) / 2 : (root.height - height) / 2
    width: (root.high ? root.width : ring.x) - x - 12
    spacing: 4
    Label { theme: root.theme; width: parent.width; text: root.mouse ? root.mouse.model : "UnixLogic MX"; strong: true; font.pixelSize: 17; wrapMode: Text.Wrap; maximumLineCount: 2 }
    Label {
      theme: root.theme
      width: parent.width
      wrapMode: Text.Wrap
      maximumLineCount: 2
      font.pixelSize: 13
      color: root.theme.quiet
      text: !root.app.service.online ? root.app.t("home.stopped") : !root.mouse ? root.app.t("home.away")
        : root.mouse.host ? root.app.t("connected.host").arg(root.mouse.host) : root.app.t("connected")
    }
    Row {
      visible: root.battery !== null
      width: parent.width
      spacing: 4
      Icon { id: bolt; visible: root.app.plugged; anchors.verticalCenter: parent.verticalCenter; scale: 0.8; name: "bolt"; color: root.tone }
      Label {
        theme: root.theme
        width: parent.width - (bolt.visible ? 24 : 0)
        wrapMode: Text.Wrap
        maximumLineCount: 2
        strong: true
        color: root.tone
        text: !root.battery ? "" : root.battery.state === "full" ? root.app.t("battery.full")
          : root.battery.state === "charging" ? root.app.t("home.charging")
          : root.app.low ? root.app.t("home.low") : root.app.t("home.discharging")
      }
    }
  }
  Ring {
    id: ring
    theme: root.theme
    x: root.high ? words.x : root.width - width - 20
    y: root.high ? words.y + words.height + 16 : (root.height - height) / 2
    width: root.high ? Math.min(160, root.height * 0.36, root.width - words.x - 20) : 84
    height: width
    thickness: root.high ? 12 : 9
    color: root.tone
    share: root.battery ? root.battery.percent / 100 : 0
    Accessible.role: Accessible.Grouping
    Accessible.name: root.app.t("home.battery")
    Label {
      anchors.centerIn: parent
      theme: root.theme
      text: root.battery ? root.battery.percent + "%" : "–"
      font.pixelSize: root.high ? 24 : 18
      strong: true
    }
  }
}
