import QtQuick

Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property bool wide: !app.narrow && height >= 470
  readonly property int margin: app.narrow ? 12 : 24

  // A narrow window that is also low scrolls, so that nothing is squeezed.
  Flickable {
    anchors.fill: parent
    contentHeight: sheet.height
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    Item {
      id: sheet
      width: root.width
      height: root.app.narrow ? Math.max(root.height, 720) : root.height

      Surface {
        id: stage
        theme: root.theme
        color: root.theme.tint(root.theme.accent)
        x: root.margin
        y: root.app.narrow ? 12 : 0
        width: root.app.narrow ? parent.width - 24 : editor.x - x - 16
        height: root.app.narrow ? 282 : parent.height - 24
        ControlMap {
          visible: root.wide
          anchors { fill: parent; margins: 20; bottomMargin: 48 }
          app: root.app
          selected: root.app.selected
          onPicked: key => root.app.selected = key
        }
        ControlList {
          visible: !root.wide
          anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
          app: root.app
          selected: root.app.selected
          onPicked: key => root.app.selected = key
        }
        Label {
          visible: root.wide
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
          theme: root.theme
          text: root.app.t("buttons.hint")
          color: root.theme.quiet
          font.pixelSize: 13
        }
      }
      Surface {
        id: editor
        theme: root.theme
        x: root.app.narrow ? 12 : parent.width - width - root.margin
        y: root.app.narrow ? stage.y + stage.height + 12 : 0
        width: root.app.narrow ? parent.width - 24 : Math.max(336, Math.min(460, parent.width * 0.27))
        height: parent.height - y - (root.app.narrow ? 12 : 24)
        Editor {
          anchors { fill: parent; margins: 20 }
          app: root.app
        }
      }
    }
  }
}
