import QtQuick

// A flat rounded area. Depth comes from the tone alone.
Rectangle {
  required property var theme
  property color outline: "transparent"
  radius: 18
  color: theme.card
  border.width: outline.a > 0 ? 2 : 0
  border.color: outline
}
