import QtQuick

// A page of settings, scrolling if needed, with the mouse always in view.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  property string title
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
    Label {
      visible: root.beside
      x: 24
      y: 20
      theme: root.theme
      text: root.title
      font.pixelSize: 24
      strong: true
    }
    Column {
      id: column
      x: 24
      y: root.beside ? 68 : 16
      width: list.width - 48
      spacing: 14
    }
  }
  Item {
    x: root.beside ? list.width : 0
    width: root.beside ? 330 : parent.width
    height: root.beside ? parent.height : 156
    Stage { visible: root.beside; anchors.fill: parent; theme: root.theme }
    MouseDrawing {
      id: drawing
      theme: root.theme
      svg: root.app.drawing
      marked: root.marked
      width: root.beside ? Math.min(260, (parent.height - 110) * 0.75) : 99
      height: implicitHeight
      x: root.beside ? (parent.width - width) / 2 : 24
      y: root.beside ? (parent.height - height - 60) / 2 : 12
    }
    Label {
      x: root.beside ? 16 : drawing.x + drawing.width + 20
      y: root.beside ? drawing.y + drawing.height + 16 : 78 + (heading.visible ? 4 : -height / 2)
      width: parent.width - x - 16
      horizontalAlignment: root.beside ? Text.AlignHCenter : Text.AlignLeft
      theme: root.theme
      text: root.caption
      wrapMode: Text.Wrap
      color: root.theme.quiet
      maximumLineCount: 3
    }
    Label {
      id: heading
      visible: !root.beside
      x: drawing.x + drawing.width + 20
      y: 46
      theme: root.theme
      text: root.title
      font.pixelSize: 22
      strong: true
    }
  }
}
