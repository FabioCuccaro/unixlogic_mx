import QtQuick
import QtQuick.Shapes

// The soft light behind the mouse.
Shape {
  id: root
  required property var theme
  ShapePath {
    strokeColor: "transparent"
    fillGradient: RadialGradient {
      centerX: root.width / 2
      centerY: root.height * 0.46
      centerRadius: Math.max(1, Math.min(root.width, root.height) * 0.55)
      focalX: centerX
      focalY: centerY
      GradientStop { position: 0; color: root.theme.glow }
      GradientStop { position: 1; color: root.theme.background }
    }
    PathRectangle { width: root.width; height: root.height }
  }
}
