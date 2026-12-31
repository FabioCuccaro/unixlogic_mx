import QtQuick

// The pages: a column with names, or a row of icons in a narrow window.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  Rectangle {
    visible: root.app.narrow
    anchors.fill: parent
    color: root.theme.cardBottom
  }
  Grid {
    x: 12
    y: root.app.narrow ? 4 : 20
    columns: root.app.narrow ? 5 : 1
    spacing: 4
    Repeater {
      model: root.app.pages
      Control {
        id: item
        required property var modelData
        theme: root.theme
        name: modelData.name
        role: Accessible.PageTab
        checked: root.app.page === modelData.key
        width: root.app.narrow ? (root.width - 24 - 16) / 5 : 176
        height: 44
        onClicked: root.app.page = modelData.key
        Raised {
          visible: item.checked
          anchors.fill: parent
          theme: root.theme
          radius: 8
          depth: 3
          upper: Qt.lighter(root.theme.accent, 1.12)
          lower: Qt.darker(root.theme.accent, 1.08)
        }
        Icon {
          x: root.app.narrow ? (parent.width - width) / 2 : 12
          anchors.verticalCenter: parent.verticalCenter
          name: item.modelData.key
          color: item.checked ? root.theme.overAccent : root.theme.foreground
        }
        Label {
          visible: !root.app.narrow
          x: 44
          anchors.verticalCenter: parent.verticalCenter
          theme: root.theme
          text: item.name
          strong: item.checked
          color: item.checked ? root.theme.overAccent : root.theme.foreground
        }
      }
    }
  }
}
