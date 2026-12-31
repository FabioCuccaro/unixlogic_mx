import QtQuick

FormPage {
  id: root
  title: "Puntamento"
  readonly property var range: app.mouse && app.mouse.dpi_range ? app.mouse.dpi_range : { min: 200, max: 8000, step: 50 }
  // Without an entry in the file the mouse keeps its own speed.
  readonly property int dpi: app.effective(["pointer", "dpi"]) ?? (app.mouse && app.mouse.dpi ? app.mouse.dpi : 1000)
  caption: "Sensore ottico, da " + range.min + " a " + range.max + " DPI"

  Card {
    theme: root.theme
    Item {
      width: parent.width
      height: 62
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - number.width - 16
        Label { theme: root.theme; width: parent.width; text: "Velocità del puntatore"; strong: true }
        Label { theme: root.theme; width: parent.width; text: "A passi di " + root.range.step; color: root.theme.quiet; font.pixelSize: 13 }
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
      name: "Velocità del puntatore"
      enabled: root.app.service.online
      from: root.range.min
      to: root.range.max
      step: root.range.step
      value: root.dpi
      onPicked: value => root.app.change(["pointer", "dpi"], Math.round(value))
    }
    Flow {
      width: parent.width
      spacing: 8
      topPadding: 14
      bottomPadding: 12
      Repeater {
        model: [800, 1000, 1600, 3200]
        PushButton {
          required property int modelData
          theme: root.theme
          name: String(modelData)
          checked: root.dpi === modelData
          enabled: root.app.service.online
          onClicked: root.app.change(["pointer", "dpi"], modelData)
        }
      }
    }
  }
  Sunken {
    theme: root.theme
    width: parent.width
    height: Math.max(140, root.viewHeight - 300)
    Label {
      anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.Wrap
      theme: root.theme
      text: "Muovi qui il mouse per provare la velocità"
      color: root.theme.quiet
    }
  }
}
