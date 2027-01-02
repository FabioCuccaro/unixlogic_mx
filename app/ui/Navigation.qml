import QtQuick

// The pages, as icons with their names: a column, or a row in a narrow window.
Rectangle {
  id: root
  required property var app
  readonly property var theme: app.theme
  color: theme.side
  Grid {
    id: grid
    x: root.app.narrow ? 12 : 8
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
        width: root.app.narrow ? (root.width - 24 - 4 * (root.app.pages.length - 1)) / root.app.pages.length : 84
        height: root.app.narrow ? 44 : 64
        focusRadius: 14
        onClicked: root.app.page = modelData.key
        Surface {
          anchors.fill: parent
          theme: root.theme
          radius: 14
          color: item.checked ? root.theme.accent : item.hovered ? root.theme.button : "transparent"
        }
        Grid {
          anchors.centerIn: parent
          columns: root.app.narrow ? 2 : 1
          spacing: root.app.narrow ? 8 : 5
          horizontalItemAlignment: Grid.AlignHCenter
          verticalItemAlignment: Grid.AlignVCenter
          Icon {
            name: item.modelData.key
            color: item.checked ? root.theme.overAccent : root.theme.foreground
          }
          Label {
            theme: root.theme
            text: item.name
            font.pixelSize: root.app.narrow ? 13 : 11
            strong: item.checked
            color: item.checked ? root.theme.overAccent : root.theme.foreground
          }
        }
      }
    }
  }
}
