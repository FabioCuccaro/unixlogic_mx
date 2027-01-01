import QtQuick

// The pages as icons: a column, or a row in a narrow window.
Rectangle {
  id: root
  required property var app
  readonly property var theme: app.theme
  color: theme.side
  Grid {
    id: grid
    x: root.app.narrow ? 12 : 16
    y: root.app.narrow ? 0 : 16
    columns: root.app.narrow ? root.app.pages.length : 1
    spacing: root.app.narrow ? 4 : 8
    Repeater {
      model: root.app.pages
      Control {
        id: item
        required property var modelData
        theme: root.theme
        name: modelData.name
        role: Accessible.PageTab
        checked: root.app.page === modelData.key
        width: root.app.narrow ? (root.width - 24 - 4 * (root.app.pages.length - 1)) / root.app.pages.length : 48
        height: root.app.narrow ? 44 : 48
        focusRadius: 14
        onClicked: root.app.page = modelData.key
        Surface {
          anchors.fill: parent
          theme: root.theme
          radius: 14
          color: item.checked ? root.theme.accent : item.hovered ? root.theme.button : "transparent"
        }
        Icon {
          anchors.centerIn: parent
          name: item.modelData.key
          color: item.checked ? root.theme.overAccent : root.theme.foreground
        }
        // The name, as the column only has room for the icon.
        Surface {
          visible: !root.app.narrow && !item.checked && (item.hovered || item.framed)
          x: parent.width + 14
          anchors.verticalCenter: parent.verticalCenter
          width: tip.implicitWidth + 24
          height: 36
          theme: root.theme
          radius: 10
          color: root.theme.foreground
          Label { id: tip; anchors.centerIn: parent; theme: root.theme; text: item.name; color: root.theme.background; strong: true }
        }
      }
    }
  }
}
