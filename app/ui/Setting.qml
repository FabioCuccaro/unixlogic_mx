import QtQuick

// A name, a line of explanation and the control on the right, or below when
// there is no room.
Item {
  id: root
  required property var theme
  property string name
  property string hint
  property bool last: false
  default property alias control: holder.data
  readonly property bool stacked: width < holder.childrenRect.width + 210
  width: parent ? parent.width : 0
  implicitHeight: (stacked ? texts.implicitHeight + holder.childrenRect.height + 10
                           : Math.max(texts.implicitHeight, holder.childrenRect.height)) + 24
  Column {
    id: texts
    y: root.stacked ? 12 : (root.height - height) / 2
    width: root.stacked ? root.width : root.width - holder.width - 16
    spacing: 2
    Label { theme: root.theme; width: parent.width; text: root.name; strong: true }
    Label {
      theme: root.theme
      width: parent.width
      visible: text !== ""
      text: root.hint
      color: root.theme.quiet
      font.pixelSize: 13
      wrapMode: Text.Wrap
    }
  }
  Item {
    id: holder
    width: childrenRect.width
    height: childrenRect.height
    x: root.stacked ? 0 : root.width - width
    y: root.stacked ? texts.y + texts.height + 10 : (root.height - height) / 2
  }
  Rectangle {
    visible: !root.last
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 1
    color: root.theme.line
  }
}
