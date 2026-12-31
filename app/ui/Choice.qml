import QtQuick

// A line of a list where one is chosen.
Control {
  id: root
  role: Accessible.RadioButton
  implicitHeight: 40
  Rectangle {
    x: 2
    anchors.verticalCenter: parent.verticalCenter
    width: 12
    height: 12
    radius: 6
    color: root.checked ? root.theme.accent : "transparent"
    border { width: 1.5; color: root.checked ? root.theme.accent : root.theme.quiet }
  }
  Label {
    anchors { left: parent.left; leftMargin: 26; right: parent.right; verticalCenter: parent.verticalCenter }
    theme: root.theme
    text: root.name
    strong: root.checked
    color: root.checked ? root.theme.accent : root.theme.foreground
  }
  Rectangle {
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 1
    color: root.theme.line
  }
}
