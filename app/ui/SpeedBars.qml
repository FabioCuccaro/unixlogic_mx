import QtQuick

// The quick speeds as bars, taller for a faster pointer. One in use that is not
// among them gets a bar of its own.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property var speeds: {
    const list = [800, 1000, 1600, 3200]
    if (list.indexOf(app.dpi) < 0) list.push(app.dpi)
    return list.sort((a, b) => a - b)
  }
  Row {
    id: bars
    anchors.fill: parent
    spacing: 8
    Repeater {
      model: root.speeds
      Control {
        id: speed
        required property int modelData
        theme: root.theme
        name: modelData + " DPI"
        role: Accessible.RadioButton
        checked: root.app.dpi === modelData
        enabled: root.app.service.online
        width: (bars.width - bars.spacing * (root.speeds.length - 1)) / root.speeds.length
        height: bars.height
        focusRadius: 10
        onClicked: root.app.change(["pointer", "dpi"], modelData)
        Rectangle {
          anchors { bottom: label.top; bottomMargin: 6 }
          width: parent.width
          // The square root keeps the slow ones visible.
          height: Math.max(8, (label.y - 6) * Math.sqrt(speed.modelData / root.speeds[root.speeds.length - 1]))
          radius: 8
          color: speed.checked ? root.theme.accent : speed.hovered ? root.theme.trace : root.theme.line
        }
        Label {
          id: label
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
          theme: root.theme
          text: speed.modelData
          font.pixelSize: 13
          strong: speed.checked
          color: speed.checked ? root.theme.foreground : root.theme.quiet
        }
      }
    }
  }
}
