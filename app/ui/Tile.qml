import QtQuick

// A card of the first page. Its title leads to the page it sums up.
Surface {
  id: root
  property string title
  property string icon
  // What the title does, in words.
  property string link
  default property alias content: body.data
  signal opened()
  Control {
    id: head
    x: 12
    y: 8
    width: parent.width - 24
    height: 36
    theme: root.theme
    name: root.link
    onClicked: root.opened()
    Icon { id: sign; x: 8; anchors.verticalCenter: parent.verticalCenter; name: root.icon; color: root.theme.quiet }
    Label {
      anchors { left: sign.right; leftMargin: 8; right: arrow.left; verticalCenter: parent.verticalCenter }
      theme: root.theme
      text: root.title
      color: head.hovered ? root.theme.foreground : root.theme.quiet
    }
    Icon { id: arrow; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
           name: "forth"; color: head.hovered ? root.theme.accent : root.theme.trace }
  }
  Item {
    id: body
    anchors { fill: parent; topMargin: 50; leftMargin: 20; rightMargin: 20; bottomMargin: 16 }
  }
}
