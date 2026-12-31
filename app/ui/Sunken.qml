import QtQuick

// The bed of a selector, a slider or a text field.
Rectangle {
  required property var theme
  radius: 9
  color: theme.sunken
  border.width: 1
  border.color: Qt.rgba(0, 0, 0, theme.shadow * 0.7)
}
