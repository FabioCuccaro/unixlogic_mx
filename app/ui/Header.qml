import QtQuick

// Name, one tab per application profile and the battery.
Raised {
  id: root
  required property var app
  // The user wants a new profile; `x` is where the button is.
  signal adding(real x)
  theme: app.theme
  radius: 0
  depth: 4
  // The same on every page, so that the pages do not move under the pointer.
  height: app.narrow ? 108 : 64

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
    visible: !root.app.perApp
    x: root.app.narrow ? 24 : 224
    y: root.app.narrow ? 60 : 0
    height: root.app.narrow ? 44 : 64
    verticalAlignment: Text.AlignVCenter
    theme: root.theme
    text: "Vale per tutte le applicazioni"
    color: root.theme.quiet
  }
  Flickable {
    id: tabs
    visible: root.app.perApp
    // Wider than the tabs by the focus frame around them.
    readonly property int frame: 5
    x: (root.app.narrow ? 12 : 224) - frame
    y: (root.app.narrow ? 60 : 10) - frame
    width: (root.app.narrow ? root.width - 12 : battery.x - 24) + frame - x
    height: 44 + 2 * frame
    clip: true
    contentWidth: row.width + 2 * frame
    flickableDirection: Flickable.HorizontalFlick
    Row {
      id: row
      x: tabs.frame
      y: tabs.frame
      spacing: 6
      Repeater {
        model: [""].concat(root.app.profiles)
        Control {
          id: tab
          required property string modelData
          theme: root.theme
          name: modelData === "" ? "Tutte" : root.app.profileName(modelData)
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
        id: plus
        theme: root.theme
        name: "Aggiungi applicazione"
        text: "+"
        implicitWidth: 44
        implicitHeight: 40
        enabled: root.app.service.online
        onClicked: root.adding(plus.mapToItem(root, 0, 0).x)
      }
    }
  }
}
