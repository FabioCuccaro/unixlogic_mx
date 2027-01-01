import QtQuick
import "Actions.js" as Actions

// The same as ControlMap where there is no room around the mouse: the drawing
// with a list beside it.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  property string selected: ""
  signal picked(string key)
  implicitHeight: 258

  MouseDrawing {
    id: small
    visible: root.width >= 380
    theme: root.theme
    svg: root.app.drawing
    width: root.width < 520 ? 135 : 180
    height: implicitHeight
    y: (root.height - height) / 2
    marked: [root.selected]
  }
  Column {
    x: small.visible ? small.width + 14 : 0
    anchors.verticalCenter: parent.verticalCenter
    width: root.width - x
    Repeater {
      model: Actions.CONTROLS
      Control {
        id: line
        required property var modelData
        theme: root.theme
        name: modelData.name + ": " + root.app.describe(modelData.key)
        checked: root.selected === modelData.key
        width: parent.width
        height: 43
        onClicked: root.picked(modelData.key)
        Surface {
          visible: line.checked
          anchors { fill: parent; margins: 1 }
          theme: root.theme
          radius: 12
          color: root.theme.button
          outline: root.theme.accent
        }
        Label {
          id: lineName
          x: 12
          width: Math.min(implicitWidth, parent.width * 0.52)
          anchors.verticalCenter: parent.verticalCenter
          theme: root.theme
          text: line.modelData.name
          color: root.theme.quiet
          font.pixelSize: 13
        }
        Label {
          anchors { left: lineName.right; right: parent.right; leftMargin: 10; rightMargin: 12; verticalCenter: parent.verticalCenter }
          horizontalAlignment: Text.AlignRight
          theme: root.theme
          text: root.app.describe(line.modelData.key)
          strong: true
          font.pixelSize: 13
        }
      }
    }
  }
}
