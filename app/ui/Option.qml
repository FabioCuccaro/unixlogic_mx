import QtQuick

// One choice out of a few, as an area with its name and what it means.
Control {
  id: root
  property string hint
  role: Accessible.RadioButton
  Surface {
    anchors.fill: parent
    theme: root.theme
    radius: 12
    color: root.checked ? root.theme.accent : root.hovered ? root.theme.line : root.theme.button
  }
  Column {
    anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
    spacing: 2
    Label {
      theme: root.theme
      width: parent.width
      text: root.name
      strong: true
      horizontalAlignment: root.hint === "" ? Text.AlignHCenter : Text.AlignLeft
      color: root.checked ? root.theme.overAccent : root.theme.foreground
    }
    Label {
      theme: root.theme
      width: parent.width
      visible: root.hint !== ""
      text: root.hint
      font.pixelSize: 13
      color: root.checked ? root.theme.overAccent : root.theme.quiet
    }
  }
}
