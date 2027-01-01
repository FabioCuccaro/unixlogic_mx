import QtQuick

Control {
  id: root
  role: Accessible.CheckBox
  implicitWidth: 52
  implicitHeight: 30
  focusRadius: 15
  Well {
    anchors.fill: parent
    theme: root.theme
    radius: 15
    color: root.checked ? root.theme.accent : root.theme.trace
  }
  Rectangle {
    x: root.checked ? 26 : 4
    y: 4
    width: 22
    height: 22
    radius: 11
    color: root.checked ? root.theme.overAccent : root.theme.background
  }
}
