import QtQuick

// Only shows the position in use: the service cannot switch computer yet.
FormPage {
  id: root
  readonly property int current: app.mouse && app.mouse.host ? app.mouse.host : 0
  caption: current ? root.app.t("hosts.caption").arg(current) : root.app.t("hosts.unknown")

  Label {
    theme: root.theme
    width: parent.width
    wrapMode: Text.Wrap
    text: root.app.t("hosts.about")
    color: root.theme.quiet
  }
  Repeater {
    model: 3
    Surface {
      id: host
      required property int index
      readonly property bool current: root.current === index + 1
      theme: root.theme
      width: parent.width
      height: 84
      outline: current ? root.theme.accent : "transparent"
      Label {
        id: number
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        theme: root.theme
        text: host.index + 1
        font.pixelSize: 30
        strong: true
        color: host.current ? root.theme.accent : root.theme.quiet
      }
      Column {
        anchors { left: number.right; right: parent.right; margins: 20; verticalCenter: parent.verticalCenter }
        Label { theme: root.theme; width: parent.width; strong: true; font.pixelSize: 16; text: host.current ? root.app.t("hosts.this") : root.app.t("hosts.position").arg(host.index + 1) }
        Label { theme: root.theme; width: parent.width; color: root.theme.quiet; font.pixelSize: 13; text: host.current ? root.app.t("hosts.now") : root.app.t("hosts.other") }
      }
    }
  }
  Label {
    theme: root.theme
    width: parent.width
    wrapMode: Text.Wrap
    maximumLineCount: 4
    text: root.app.t("hosts.pair")
    color: root.theme.quiet
    font.pixelSize: 13
  }
}
