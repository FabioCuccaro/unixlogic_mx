import QtQuick
import QtQuick.Shapes
import "Actions.js" as Actions

// The mouse in the middle, with a label for each control joined to its place.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  // Empty when nothing is being edited.
  property string selected: ""
  signal picked(string key)

  readonly property real labelWidth: Math.min(164, Math.max(156, width * 0.24))
  // Fits the space left by the labels on both sides.
  readonly property real drawingWidth: Math.max(120, Math.min(360, width - 2 * labelWidth - 44, (height - 16) * 0.75))
  // The lines to the drawing must not cross each other or another control.
  readonly property var places: ({
    middle: { right: true, row: 0 }, top: { right: true, row: 1 }, thumbwheel: { right: true, row: 2 },
    forward: { right: false, row: 0 }, back: { right: false, row: 1 }, thumb: { right: false, row: 2 }
  })
  function rowY(place) {
    // Rows are at least as far apart as a label is high, and all in view.
    const step = Math.max(62, drawing.height * 0.17)
    const first = drawing.y + drawing.height * (place.right ? 0.2 : 0.36)
    return Math.max(28, Math.min(first, height - 2 * step - 28)) + place.row * step
  }

  MouseDrawing {
    id: drawing
    theme: root.theme
    svg: root.app.drawing
    name: root.app.t("drawing")
    width: root.drawingWidth
    height: implicitHeight
    x: (root.width - width) / 2
    y: (root.height - height) / 2
    marked: [root.selected]
  }
  Repeater {
    model: Actions.CONTROLS
    Item {
      id: entry
      required property string modelData
      readonly property var place: root.places[modelData]
      readonly property bool current: root.selected === modelData
      readonly property color tone: current || label.hovered ? root.theme.accent : root.theme.trace
      // The side of the control that faces its label.
      readonly property point target: {
        const center = drawing.center(modelData)
        const side = (drawing.places[modelData].width / 2 + 3) * drawing.unit
        return Qt.point(drawing.x + center.x + (place.right ? side : -side), drawing.y + center.y)
      }
      readonly property real middle: root.rowY(place)
      readonly property real edge: place.right ? label.x : label.x + label.width
      anchors.fill: parent
      Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: entry.tone
          strokeWidth: 1.5
          fillColor: "transparent"
          startX: entry.edge
          startY: entry.middle
          PathLine { x: entry.edge + (entry.place.right ? -14 : 14); y: entry.middle }
          PathLine { x: entry.target.x; y: entry.target.y }
        }
      }
      Rectangle {
        x: entry.target.x - 3.5
        y: entry.target.y - 3.5
        width: 7
        height: 7
        radius: 3.5
        color: entry.tone
      }
      Control {
        id: label
        theme: root.theme
        name: root.app.controlName(entry.modelData) + ": " + root.app.describe(entry.modelData)
        checked: entry.current
        width: root.labelWidth
        height: 54
        // Not too far from the mouse in a large window.
        x: entry.place.right ? Math.min(root.width - width, drawing.x + drawing.width + 90)
                             : Math.max(0, drawing.x - 90 - width)
        y: entry.middle - height / 2
        focusRadius: 14
        onClicked: root.picked(entry.modelData)
        Surface {
          anchors.fill: parent
          theme: root.theme
          radius: 14
          color: root.theme.button
          outline: entry.current ? root.theme.accent : "transparent"
        }
        Column {
          anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
          Label { theme: root.theme; width: parent.width; text: root.app.controlName(entry.modelData); color: root.theme.quiet; font.pixelSize: 12 }
          Label { theme: root.theme; width: parent.width; text: root.app.describe(entry.modelData); strong: true; font.pixelSize: 13 }
        }
      }
    }
  }
}
