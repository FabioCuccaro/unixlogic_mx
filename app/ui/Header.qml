import QtQuick

// The title, one tab per application profile and the battery.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  // The user wants a new profile; `x` is where the button is.
  signal adding(real x)
  // The same on every page, so that the pages do not move under the pointer.
  height: app.narrow ? 108 : 76

  Rectangle { visible: root.app.narrow; anchors.fill: parent; color: root.theme.side }
  Label {
    id: title
    x: root.app.narrow ? 20 : 24
    height: root.app.narrow ? 64 : 76
    width: Math.min(implicitWidth, (root.app.narrow ? battery.x : 200) - x + 8)
    verticalAlignment: Text.AlignVCenter
    theme: root.theme
    text: root.app.pages.find(page => page.key === root.app.page).name
    font.pixelSize: 22
    strong: true
  }
  Battery {
    id: battery
    // The settings show it in full.
    visible: root.app.page !== "settings" || root.app.narrow
    anchors { right: parent.right; rightMargin: root.app.narrow ? 20 : 24 }
    height: title.height
    app: root.app
  }
  Flickable {
    id: tabs
    // Wider than the tabs by the focus frame around them.
    readonly property int frame: 5
    x: (root.app.narrow ? 12 : 224) - frame
    y: (root.app.narrow ? 56 : 16) - frame
    width: (root.app.narrow ? root.width - 12 : battery.x - 24) + frame - x
    height: 44 + 2 * frame
    clip: true
    contentWidth: row.width + 2 * frame
    flickableDirection: Flickable.HorizontalFlick
    Row {
      id: row
      x: tabs.frame
      y: tabs.frame
      spacing: 8
      Repeater {
        model: [""].concat(root.app.profiles)
        Control {
          id: tab
          required property string modelData
          theme: root.theme
          name: modelData === "" ? root.app.t("profile.all") : root.app.profileName(modelData)
          role: Accessible.PageTab
          checked: root.app.profile === modelData
          width: text.implicitWidth + 32
          height: 44
          focusRadius: 22
          onClicked: root.app.profile = modelData
          Surface {
            anchors.fill: parent
            theme: root.theme
            radius: 22
            color: tab.checked ? root.theme.accent : tab.hovered ? root.theme.button : root.theme.card
          }
          Label {
            id: text
            anchors.centerIn: parent
            theme: root.theme
            text: tab.name
            strong: tab.checked
            color: tab.checked ? root.theme.overAccent : root.theme.foreground
          }
        }
      }
      PushButton {
        id: plus
        theme: root.theme
        name: root.app.t("header.add")
        text: "+"
        rounding: 22
        implicitWidth: 44
        enabled: root.app.service.online
        onClicked: root.adding(plus.mapToItem(root, 0, 0).x)
      }
    }
  }
}
