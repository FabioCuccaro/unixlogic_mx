import QtQuick

Control {
  id: root
  role: Accessible.CheckBox
  implicitWidth: 52
  implicitHeight: 30
  focusRadius: 15
  Sunken {
    anchors.fill: parent
    theme: root.theme
    radius: 15
    color: root.checked ? root.theme.accent : root.theme.line
  }
  Rectangle {
    x: root.checked ? 26 : 4
    y: 4
    width: 22
    height: 22
    radius: 11
    gradient: Gradient {
      GradientStop { position: 0; color: "#ffffff" }
      GradientStop { position: 1; color: "#c3c7d1" }
    }
  }
}
