import QtQuick

Text {
  required property var theme
  property bool strong: false
  textFormat: Text.PlainText
  color: theme.foreground
  font.family: theme.font
  font.pixelSize: 14
  font.bold: strong
  elide: Text.ElideRight
}
