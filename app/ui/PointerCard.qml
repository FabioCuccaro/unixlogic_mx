import QtQuick

// How fast the pointer moves.
Tile {
  id: root
  required property var app
  readonly property var range: app.mouse && app.mouse.dpi_range ? app.mouse.dpi_range : { min: 200, max: 8000, step: 50 }
  theme: app.theme
  title: root.app.t("pointer.speed")
  icon: "pointer"
  note: root.app.t("pointer.range").arg(root.range.min).arg(root.range.max)
  Label {
    id: number
    theme: root.theme
    text: Math.round(speed.shown)
    font.pixelSize: 40
    strong: true
    Label {
      anchors { left: parent.right; leftMargin: 8; baseline: parent.baseline }
      theme: root.theme
      text: "DPI"
      color: root.theme.quiet
    }
  }
  Dial {
    id: speed
    anchors { top: number.bottom; topMargin: 4 }
    width: parent.width
    theme: root.theme
    name: root.app.t("pointer.speed")
    enabled: root.app.service.online
    from: root.range.min
    to: root.range.max
    step: root.range.step
    value: root.app.dpi
    onPicked: value => root.app.change(["pointer", "dpi"], Math.round(value))
  }
  SpeedBars {
    anchors { left: parent.left; right: parent.right; top: speed.bottom; topMargin: 12; bottom: parent.bottom }
    app: root.app
  }
}
