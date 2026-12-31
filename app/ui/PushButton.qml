import QtQuick

Control {
  id: root
  property string text: name
  property bool primary: false
  implicitWidth: label.implicitWidth + 32
  implicitHeight: 44
  Raised {
    anchors.fill: parent
    theme: root.theme
    radius: 7
    depth: 3
    upper: root.primary ? Qt.lighter(root.theme.accent, 1.12) : root.theme.buttonTop
    lower: root.primary ? Qt.darker(root.theme.accent, 1.08) : root.theme.buttonBottom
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
