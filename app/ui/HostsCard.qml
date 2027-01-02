import QtQuick

// Only shows the position in use: the service cannot switch computer yet.
Tile {
  id: root
  required property var app
  readonly property int host: app.mouse && app.mouse.host ? app.mouse.host : 0
  theme: app.theme
  title: root.app.t("hosts.title")
  icon: "hosts"
  note: root.host ? "" : root.app.t("hosts.unknown")
  Row {
    id: boxes
    width: parent.width
    height: hint.y - 10
    spacing: 8
    Repeater {
      model: 3
      Surface {
        id: box
        required property int index
        readonly property bool current: root.host === index + 1
        theme: root.theme
        width: (boxes.width - 16) / 3
        height: boxes.height
        radius: 12
        color: current ? root.theme.accent : root.theme.button
        Column {
          anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
          Label { theme: root.theme; text: box.index + 1; strong: true; font.pixelSize: 20; color: box.current ? root.theme.overAccent : root.theme.foreground }
          Label { theme: root.theme; width: parent.width; font.pixelSize: 12; text: box.current ? root.app.t("home.this") : root.host ? root.app.t("home.other") : "–"; color: box.current ? root.theme.overAccent : root.theme.quiet }
        }
      }
    }
  }
  Label {
    id: hint
    anchors.bottom: parent.bottom
    theme: root.theme
    width: parent.width
    wrapMode: Text.Wrap
    maximumLineCount: 2
    text: root.app.t("home.switch")
    color: root.theme.quiet
    font.pixelSize: 13
  }
}
