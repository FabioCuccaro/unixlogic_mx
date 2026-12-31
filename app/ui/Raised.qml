import QtQuick

// A surface above the page: a gradient, a lit top edge and a soft shadow. The
// shadow is a few plain rectangles, cheaper than a blur and with no animation.
Item {
  id: root
  required property var theme
  property real radius: 10
  property color upper: theme.cardTop
  property color lower: theme.cardBottom
  property int depth: 6
  property color outline: "transparent"

  Repeater {
    model: root.depth
    Rectangle {
      required property int index
      x: -index * 0.6
      y: index
      width: root.width + index * 1.2
      height: root.height + index * 0.8
      radius: root.radius + index
      color: Qt.rgba(0, 0, 0, root.theme.shadow / (root.depth + 1))
    }
  }
  Rectangle {
    anchors.fill: parent
    radius: root.radius
    gradient: Gradient {
      GradientStop { position: 0; color: root.upper }
      GradientStop { position: 1; color: root.lower }
    }
  }
  Rectangle {
    x: root.radius
    width: parent.width - 2 * root.radius
    height: 1
    color: root.theme.highlight
  }
  Rectangle {
    anchors.fill: parent
    radius: root.radius
    color: "transparent"
    border.width: root.outline.a > 0 ? 2 : 0
    border.color: root.outline
  }
}
