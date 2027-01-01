import QtQuick
import QtQuick.Shapes

Shape {
  id: root
  property string name
  property color color
  readonly property var paths: ({
    home: "M3 9L10 3L17 9V17H12V12H8V17H3Z",
    profiles: "M3 4H17V16H3ZM3 8H17",
    forth: "M8 5L13 10L8 15",
    buttons: "M6 3H14A4 4 0 0 1 17 7V13A4 4 0 0 1 14 17H6A4 4 0 0 1 3 13V7A4 4 0 0 1 6 3ZM10 3V9M3 9H17",
    pointer: "M4 3L16 9L11 11L9 16Z",
    scroll: "M10 2V18M6 6L10 2L14 6M6 14L10 18L14 14",
    hosts: "M2 4H13V11H2ZM5 14H10M12 8H18V16H12Z",
    settings: "M3 6H17M3 14H17M7 4V8M13 12V16",
    up: "M10 16V4M5 9L10 4L15 9",
    down: "M10 4V16M5 11L10 16L15 11",
    left: "M9 5L4 10L9 15M4 10H16",
    right: "M11 5L16 10L11 15M16 10H4",
    click: "M10 7A3 3 0 0 1 10 13A3 3 0 0 1 10 7M10 2V4M10 16V18M2 10H4M16 10H18",
    bolt: "M11 2L4 11H9L8 18L16 8H11Z"
  })
  width: 20
  height: 20
  preferredRendererType: Shape.CurveRenderer
  ShapePath {
    strokeColor: root.color
    strokeWidth: 1.6
    fillColor: root.name === "bolt" ? root.color : "transparent"
    capStyle: ShapePath.RoundCap
    joinStyle: ShapePath.RoundJoin
    PathSvg { path: root.paths[root.name] || "" }
  }
}
