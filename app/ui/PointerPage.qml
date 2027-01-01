import QtQuick

FormPage {
  id: root
  readonly property var range: app.mouse && app.mouse.dpi_range ? app.mouse.dpi_range : { min: 200, max: 8000, step: 50 }
  caption: root.app.t("pointer.caption").arg(range.min).arg(range.max)

  Card {
    theme: root.theme
    Item {
      width: parent.width
      height: 62
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - number.width - 16
        Label { theme: root.theme; width: parent.width; text: root.app.t("pointer.speed"); strong: true }
        Label { theme: root.theme; width: parent.width; text: root.app.t("pointer.step").arg(root.range.step); color: root.theme.quiet; font.pixelSize: 13 }
      }
      Label {
        id: number
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        theme: root.theme
        text: Math.round(dial.shown) + " DPI"
        font.pixelSize: 28
        strong: true
      }
    }
    Dial {
      id: dial
      width: parent.width
      theme: root.theme
      name: root.app.t("pointer.speed")
      enabled: root.app.service.online
      from: root.range.min
      to: root.range.max
      step: root.range.step
      value: root.app.dpi
      onPicked: value => root.app.change(["pointer", "dpi"], Math.round(value))
    }
    Item {
      width: parent.width
      height: 168
      SpeedBars { anchors { fill: parent; topMargin: 16; bottomMargin: 8 } app: root.app }
    }
  }
  Surface {
    theme: root.theme
    width: parent.width
    height: Math.max(140, root.viewHeight - 316)
    Label {
      anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.Wrap
      theme: root.theme
      text: root.app.t("pointer.try")
      color: root.theme.quiet
    }
  }
}
