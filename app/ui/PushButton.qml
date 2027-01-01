import QtQuick

Control {
  id: root
  property string text: name
  property bool primary: false
  property real rounding: 12
  focusRadius: rounding
  implicitWidth: label.implicitWidth + 32
  implicitHeight: 44
  Surface {
    anchors.fill: parent
    theme: root.theme
    radius: root.rounding
    color: root.primary ? root.theme.accent : root.hovered ? root.theme.line : root.theme.button
    outline: root.checked ? root.theme.accent : "transparent"
  }
  Label {
    id: label
    anchors.centerIn: parent
    width: Math.min(implicitWidth, root.width - 12)
    theme: root.theme
    text: root.text
    strong: root.primary
    color: root.primary ? root.theme.overAccent : root.theme.foreground
  }
}
