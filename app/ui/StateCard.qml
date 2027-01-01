import QtQuick

// The service and the file it reads.
Tile {
  id: root
  required property var app
  theme: app.theme
  title: root.app.t("settings.state")
  icon: "settings"
  Column {
    width: parent.width
    Setting {
      theme: root.theme
      name: root.app.t("settings.service")
      hint: root.app.t("settings.service.hint")
      Label {
        theme: root.theme
        strong: true
        text: root.app.service.online ? root.app.t("settings.running") : root.app.t("settings.stopped")
        color: root.app.service.online ? root.theme.good : root.theme.bad
      }
    }
    Setting {
      theme: root.theme
      name: root.app.t("settings.profile")
      Label { theme: root.theme; strong: true; text: root.app.status && root.app.status.profile ? root.app.profileName(root.app.status.profile) : root.app.t("profile.all") }
    }
    Item {
      width: parent.width
      height: 106
      Label { id: fileTitle; y: 10; theme: root.theme; text: root.app.t("settings.file"); strong: true }
      Label {
        anchors { left: fileTitle.right; leftMargin: 12; right: parent.right; baseline: fileTitle.baseline }
        horizontalAlignment: Text.AlignRight
        theme: root.theme
        // The end of the path says more than its start.
        elide: Text.ElideLeft
        text: root.app.service.file || root.app.t("settings.nofile")
        color: root.theme.quiet
        font.pixelSize: 13
      }
      Row {
        id: fileButtons
        y: 40
        width: parent.width
        spacing: 10
        PushButton { width: (fileButtons.width - 10) / 2; theme: root.theme; name: root.app.t("settings.openfile"); enabled: root.app.service.file !== ""; onClicked: root.app.service.openFile() }
        PushButton { width: (fileButtons.width - 10) / 2; theme: root.theme; name: root.app.t("settings.reload"); enabled: root.app.service.online; onClicked: root.app.service.reload() }
      }
    }
  }
}
