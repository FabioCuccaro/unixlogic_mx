import QtQuick

// What every clickable thing shares: focus, keyboard and accessibility.
Item {
  id: root
  required property var theme
  property string name
  property bool checked: false
  property int role: Accessible.Button
  property real focusRadius: 12
  readonly property bool hovered: mouse.containsMouse
  // Reached with the keyboard.
  readonly property bool framed: activeFocus && !mouse.byMouse
  signal clicked()

  activeFocusOnTab: true
  opacity: enabled ? 1 : 0.45
  Accessible.role: role
  Accessible.name: name
  Accessible.checked: checked
  Accessible.onPressAction: clicked()
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()

  // Above the content that each control adds.
  Rectangle {
    z: 10
    visible: root.framed
    anchors { fill: parent; margins: -4 }
    radius: root.focusRadius + 3
    color: "transparent"
    border { width: 2; color: root.theme.accent }
  }
  MouseArea {
    id: mouse
    property bool byMouse: false
    z: 5
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onPressed: { byMouse = true; root.forceActiveFocus() }
    onClicked: root.clicked()
  }
  onActiveFocusChanged: if (!activeFocus) mouse.byMouse = false
}
