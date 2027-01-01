import QtQuick

// A page of settings, scrolling if needed, with the mouse always in view.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  property string caption
  property var marked: []
  default property alias content: column.data
  // Room left for the mouse: beside the settings, or above them.
  readonly property bool beside: width >= 760
  readonly property real viewHeight: list.height

  Flickable {
    id: list
    y: root.beside ? 0 : 156
    width: root.beside ? parent.width - 330 : parent.width
    height: parent.height - y
    clip: true
    contentHeight: column.y + column.height + 24
    boundsBehavior: Flickable.StopAtBounds
    Column {
      id: column
      x: root.app.narrow ? 12 : 24
      y: root.beside ? 0 : 12
      width: list.width - 2 * x
      spacing: 14
    }
  }
  Item {
    x: root.beside ? list.width : 0
    width: root.beside ? 330 : parent.width
    height: root.beside ? parent.height : 156
    Surface {
      theme: root.theme
      color: root.theme.tint(root.theme.accent)
      anchors { fill: parent; leftMargin: root.beside ? 0 : 12; rightMargin: root.beside ? 24 : 12; topMargin: root.beside ? 0 : 12; bottomMargin: root.beside ? 24 : 0 }
    }
    MouseDrawing {
      id: drawing
      theme: root.theme
      svg: root.app.drawing
      name: root.app.t("drawing")
      marked: root.marked
      width: root.beside ? Math.min(260, (parent.height - 110) * 0.75) : 99
      height: implicitHeight
      x: root.beside ? (parent.width - 24 - width) / 2 : 28
      y: root.beside ? (parent.height - height - 84) / 2 : 18
    }
    Label {
      x: root.beside ? 16 : drawing.x + drawing.width + 20
      y: root.beside ? drawing.y + drawing.height + 16 : 12 + (parent.height - 12 - height) / 2
      width: parent.width - x - (root.beside ? 40 : 28)
      horizontalAlignment: root.beside ? Text.AlignHCenter : Text.AlignLeft
      theme: root.theme
      text: root.caption
      wrapMode: Text.Wrap
      color: root.theme.quiet
      maximumLineCount: 3
    }
  }
}
