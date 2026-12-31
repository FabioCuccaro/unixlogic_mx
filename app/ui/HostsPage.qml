import QtQuick

// Only shows the position in use: the service cannot switch computer yet.
FormPage {
  id: root
  title: "Easy-Switch"
  readonly property int current: app.mouse && app.mouse.host ? app.mouse.host : 0
  caption: current ? "Collegato via Bluetooth al computer " + current : "Posizione sconosciuta"

  Label {
    theme: root.theme
    width: parent.width
    wrapMode: Text.Wrap
    text: "Il mouse ricorda tre computer e passa dall'uno all'altro con il pulsante sotto la scocca."
    color: root.theme.quiet
  }
  Repeater {
    model: 3
    Raised {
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
        Label { theme: root.theme; width: parent.width; strong: true; font.pixelSize: 16; text: host.current ? "Questo computer" : "Posizione " + (host.index + 1) }
        Label { theme: root.theme; width: parent.width; color: root.theme.quiet; font.pixelSize: 13; text: host.current ? "Collegato ora" : "Un altro computer, oppure libera" }
      }
    }
  }
  Label {
    theme: root.theme
    width: parent.width
    wrapMode: Text.Wrap
    maximumLineCount: 4
    text: "Per abbinare un computer nuovo, tieni premuto quel pulsante finché la spia lampeggia in fretta."
    color: root.theme.quiet
    font.pixelSize: 13
  }
}
