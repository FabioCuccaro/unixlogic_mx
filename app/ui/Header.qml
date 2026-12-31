import QtQuick

// Name, one tab per application profile and the battery.
Raised {
  id: root
  required property var app
  theme: app.theme
  radius: 0
  depth: 4
  height: app.narrow && app.perApp ? 108 : 64

  Label {
    id: title
    x: 24
    height: 64
    verticalAlignment: Text.AlignVCenter
    theme: root.theme
    text: root.app.mouse ? root.app.mouse.model : "UnixLogic MX"
    font.pixelSize: 18
    strong: true
  }
  Battery {
    id: battery
    anchors { right: parent.right; rightMargin: 24 }
    height: 64
    app: root.app
  }
  Label {
    visible: !root.app.perApp && !root.app.narrow
    x: 224
    height: 64
    verticalAlignment: Text.AlignVCenter
    theme: root.theme
    text: "Vale per tutte le applicazioni"
    color: root.theme.quiet
  }
  Flickable {
    id: tabs
    visible: root.app.perApp
    x: root.app.narrow ? 12 : 224
    y: root.app.narrow ? 60 : 10
    width: (root.app.narrow ? root.width - 12 : battery.x - 24) - x
    height: 44
    clip: true
    contentWidth: row.width
    flickableDirection: Flickable.HorizontalFlick
    Row {
      id: row
      spacing: 6
      Repeater {
        model: [""].concat(root.app.profiles)
        Control {
          id: tab
          required property string modelData
          theme: root.theme
          name: modelData === "" ? "Tutte" : modelData.charAt(0).toUpperCase() + modelData.slice(1)
          role: Accessible.PageTab
          checked: root.app.profile === modelData
          width: text.implicitWidth + 32
          height: 44
          onClicked: root.app.profile = modelData
          Label {
            id: text
            anchors.centerIn: parent
            theme: root.theme
            text: tab.name
            strong: tab.checked
          }
          Rectangle {
            visible: tab.checked
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 3
            color: root.theme.accent
          }
        }
      }
      PushButton {
        visible: !adding.visible
        theme: root.theme
        name: "Aggiungi applicazione"
        text: "+"
        implicitWidth: 44
        implicitHeight: 40
        enabled: root.app.service.online
        onClicked: { adding.visible = true; adding.focusInput() }
      }
      Field {
        id: adding
        visible: false
        theme: root.theme
        width: 250
        implicitHeight: 40
        name: "Classe della finestra"
        hint: "classe, per esempio chromium"
        onAccepted: value => { root.app.addProfile(value); text = ""; visible = false }
        Keys.onEscapePressed: { text = ""; visible = false }
      }
    }
  }
}
