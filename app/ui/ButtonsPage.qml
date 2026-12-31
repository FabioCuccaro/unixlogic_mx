import QtQuick
import QtQuick.Shapes
import "Actions.js" as Actions

Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property bool wide: !app.narrow && height >= 560

  function describe(key) {
    if (key === "thumbwheel") {
      const choice = Actions.thumbwheel(root.app.effective(["thumbwheel"]))
      const found = Actions.THUMBWHEEL.find(entry => entry.value === choice)
      return choice === "scroll" ? Actions.DEFAULTS.thumbwheel : found ? found.name : "Personale"
    }
    const value = root.app.button(key)
    return typeof value === "string" ? Actions.name(value, key) : "Gesti"
  }

  // A narrow window that is also low scrolls, so that nothing is squeezed.
  Flickable {
    anchors.fill: parent
    contentHeight: sheet.height
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    Item {
      id: sheet
      width: root.width
      height: root.app.narrow ? Math.max(root.height, 720) : root.height

      // Wide: the mouse in the middle with a label for each control.
      Item {
        id: stage
        visible: root.wide
        width: parent.width - 360
        height: parent.height
        Stage { anchors.fill: parent; theme: root.theme }

        // Fits the space left by the labels on both sides.
        readonly property real drawingWidth: Math.min(360, width - 2 * 172 - 24, (height - 110) * 0.75)
        // The lines to the drawing must not cross each other or another control.
        readonly property var places: ({
          middle: { right: true, row: 0 }, top: { right: true, row: 1 }, thumbwheel: { right: true, row: 2 },
          forward: { right: false, row: 0 }, back: { right: false, row: 1 }, thumb: { right: false, row: 2 }
        })
        function rowY(place) {
          // Rows are at least as far apart as a label is high.
          const step = Math.max(62, drawing.height * (place.right ? 0.2 : 0.16))
          return drawing.y + drawing.height * (place.right ? 0.22 : 0.34) + place.row * step
        }

        MouseDrawing {
          id: drawing
          theme: root.theme
          svg: root.app.drawing
          width: stage.drawingWidth
          height: implicitHeight
          x: (stage.width - width) / 2
          y: Math.max(16, (stage.height - 50 - height) / 2)
          marked: [root.app.selected]
        }
        Repeater {
          model: Actions.CONTROLS
          Item {
            id: entry
            required property var modelData
            readonly property var place: stage.places[modelData.key]
            readonly property bool current: root.app.selected === modelData.key
            // The side of the control that faces its label.
            readonly property point target: {
              const center = drawing.center(modelData.key)
              const side = (drawing.places[modelData.key].width / 2 + 3) * drawing.unit
              return Qt.point(drawing.x + center.x + (place.right ? side : -side), drawing.y + center.y)
            }
            readonly property real middle: stage.rowY(place)
            readonly property real edge: place.right ? label.x : label.x + label.width
            anchors.fill: parent
            Shape {
              preferredRendererType: Shape.CurveRenderer
              ShapePath {
                strokeColor: entry.current ? root.theme.accent : root.theme.mix(root.theme.background, root.theme.foreground, 0.42)
                strokeWidth: 1.25
                fillColor: "transparent"
                startX: entry.edge
                startY: entry.middle
                PathLine { x: entry.edge + (entry.place.right ? -20 : 20); y: entry.middle }
                PathLine { x: entry.target.x; y: entry.target.y }
              }
            }
            Rectangle {
              x: entry.target.x - 3
              y: entry.target.y - 3
              width: 6
              height: 6
              radius: 3
              color: entry.current ? root.theme.accent : root.theme.quiet
            }
            Control {
              id: label
              theme: root.theme
              name: entry.modelData.name + ": " + root.describe(entry.modelData.key)
              checked: entry.current
              width: 164
              height: 54
              x: entry.place.right ? stage.width - width - 8 : 8
              y: entry.middle - height / 2
              onClicked: root.app.selected = entry.modelData.key
              Raised {
                anchors.fill: parent
                theme: root.theme
                radius: 7
                depth: 3
                upper: root.theme.buttonTop
                lower: root.theme.buttonBottom
                outline: entry.current ? root.theme.accent : "transparent"
              }
              Column {
                anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                Label { theme: root.theme; width: parent.width; text: entry.modelData.name; color: root.theme.quiet; font.pixelSize: 12 }
                Label { theme: root.theme; width: parent.width; text: root.describe(entry.modelData.key); strong: true; font.pixelSize: 13 }
              }
            }
          }
        }
        Label {
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
          theme: root.theme
          text: "Scegli un comando per cambiarlo"
          color: root.theme.quiet
          font.pixelSize: 13
        }
      }

      // Narrow or low: the drawing with a list beside it.
      Item {
        id: compact
        visible: !root.wide
        width: root.app.narrow ? parent.width : parent.width - 360
        height: root.app.narrow ? 276 : parent.height
        MouseDrawing {
          id: small
          visible: compact.width >= 420
          theme: root.theme
          svg: root.app.drawing
          width: 180
          height: 240
          x: 16
          y: 14
          marked: [root.app.selected]
        }
        Column {
          x: small.visible ? small.x + small.width + 14 : 14
          y: 6
          width: compact.width - x - 14
          Repeater {
            model: Actions.CONTROLS
            Control {
              id: line
              required property var modelData
              theme: root.theme
              name: modelData.name + ": " + root.describe(modelData.key)
              checked: root.app.selected === modelData.key
              width: parent.width
              height: 43
              onClicked: root.app.selected = modelData.key
              Rectangle {
                visible: line.checked
                anchors { fill: parent; margins: 1 }
                radius: 7
                color: "transparent"
                border { width: 2; color: root.theme.accent }
              }
              Label {
                id: lineName
                x: 10
                width: Math.min(implicitWidth, parent.width * 0.52)
                anchors.verticalCenter: parent.verticalCenter
                theme: root.theme
                text: line.modelData.name
                color: root.theme.quiet
                font.pixelSize: 13
              }
              Label {
                anchors { left: lineName.right; right: parent.right; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                horizontalAlignment: Text.AlignRight
                theme: root.theme
                text: root.describe(line.modelData.key)
                strong: true
                font.pixelSize: 13
              }
            }
          }
        }
      }

      Raised {
        theme: root.theme
        x: root.app.narrow ? 12 : parent.width - width - 16
        y: root.app.narrow ? compact.height + 4 : 16
        width: root.app.narrow ? parent.width - 24 : 336
        height: parent.height - y - 16
        Editor {
          anchors { fill: parent; margins: 16 }
          app: root.app
        }
      }
    }
  }
}
