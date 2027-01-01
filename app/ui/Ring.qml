import QtQuick
import QtQuick.Shapes

// A share of a whole, clockwise from the top.
Item {
  id: root
  required property var theme
  property real share
  property real thickness: 14
  property color color: theme.good
  default property alias content: center.data

  component Arc: ShapePath {
    property real sweep: 360
    fillColor: "transparent"
    strokeWidth: root.thickness
    capStyle: ShapePath.RoundCap
    PathAngleArc {
      centerX: root.width / 2
      centerY: root.height / 2
      radiusX: (root.width - root.thickness) / 2
      radiusY: radiusX
      startAngle: -90
      sweepAngle: sweep
    }
  }
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    Arc { strokeColor: root.theme.line }
    Arc {
      strokeColor: root.share > 0 ? root.color : "transparent"
      sweep: Math.min(1, root.share) * 360
    }
  }
  Item { id: center; anchors.fill: parent }
}
