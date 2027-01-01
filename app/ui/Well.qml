import QtQuick

// The bed of a selector, a slider or a text field: the page showing through.
Rectangle {
  required property var theme
  radius: 14
  color: theme.background
}
