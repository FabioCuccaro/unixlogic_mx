import QtQuick

// A card with a title, and room for a note or a button at its right.
Surface {
  id: root
  property string title
  property string icon
  property string note
  default property alias content: body.data
  Icon { id: sign; x: 20; y: 16; name: root.icon; color: root.theme.quiet }
  Label {
    anchors { left: sign.right; leftMargin: 8; right: aside.left; rightMargin: 8; verticalCenter: sign.verticalCenter }
    theme: root.theme
    text: root.title
    strong: true
  }
  Label {
    id: aside
    anchors { right: parent.right; rightMargin: 20; verticalCenter: sign.verticalCenter }
    width: Math.min(implicitWidth, root.width * 0.55)
    theme: root.theme
    text: root.note
    color: root.theme.quiet
    font.pixelSize: 13
  }
  Item {
    id: body
    anchors { fill: parent; topMargin: 50; leftMargin: 20; rightMargin: 20; bottomMargin: 16 }
  }
}
