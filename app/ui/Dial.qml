import QtQuick

// A slider. The value is sent when the knob is let go, not at every pixel, so
// the file is written once per change.
Item {
  id: root
  required property var theme
  property string name
  property real value
  property real from
  property real to
  property real step: 1
  // Follows the hand while dragging, the real value otherwise.
  readonly property real shown: area.pressed ? area.target : value
  signal picked(real value)

  implicitHeight: 32
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  Accessible.name: name

  function snap(value) {
    return Math.max(from, Math.min(to, from + Math.round((value - from) / step) * step))
  }
  Keys.onLeftPressed: picked(snap(value - step))
  Keys.onRightPressed: picked(snap(value + step))

  readonly property real place: to > from ? (Math.max(from, Math.min(to, shown)) - from) / (to - from) : 0

  Sunken {
    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
    theme: root.theme
    height: 10
    radius: 5
    Rectangle {
      width: knob.x + 13
      height: parent.height
      radius: 5
      color: root.theme.accent
    }
  }
  Rectangle {
    id: knob
    x: root.place * (root.width - width)
    anchors.verticalCenter: parent.verticalCenter
    width: 26
    height: 26
    radius: 13
    border { width: root.activeFocus ? 2 : 1; color: root.activeFocus ? root.theme.accent : Qt.rgba(0, 0, 0, 0.3) }
    gradient: Gradient {
      GradientStop { position: 0; color: "#ffffff" }
      GradientStop { position: 1; color: "#b6bbc7" }
    }
  }
  MouseArea {
    id: area
    property real target: 0
    anchors.fill: parent
    preventStealing: true
    function follow(x) {
      target = root.snap(root.from + (x - 13) / (root.width - 26) * (root.to - root.from))
    }
    onPressed: event => { root.forceActiveFocus(); follow(event.x) }
    onPositionChanged: event => follow(event.x)
    onReleased: if (target !== root.value) root.picked(target)
  }
}
