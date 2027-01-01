import QtQuick

FormPage {
  id: root
  caption: root.app.t("settings.caption")

  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: root.app.t("settings.file")
      hint: root.app.service.file || root.app.t("settings.nofile")
      last: true
      Row {
        spacing: 10
        PushButton { theme: root.theme; name: root.app.t("settings.openfile"); enabled: root.app.service.file !== ""; onClicked: root.app.service.openFile() }
        PushButton { theme: root.theme; name: root.app.t("settings.reload"); enabled: root.app.service.online; onClicked: root.app.service.reload() }
      }
    }
  }
  Label { theme: root.theme; text: root.app.t("settings.profiles"); strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      visible: root.app.profiles.length === 0
      theme: root.theme
      last: true
      name: root.app.t("settings.noprofile")
      hint: root.app.t("settings.noprofile.hint")
    }
    Repeater {
      model: root.app.profiles
      Setting {
        id: entry
        required property string modelData
        required property int index
        theme: root.theme
        name: root.app.profileName(modelData)
        hint: root.app.classes(modelData).join(", ")
        last: index === root.app.profiles.length - 1
        PushButton {
          // Asks once more, because a removed profile does not come back.
          property bool sure: false
          theme: root.theme
          name: sure ? root.app.t("settings.confirm") : root.app.t("settings.remove")
          enabled: root.app.service.online
          onClicked: {
            if (!sure) { sure = true; return }
            root.app.history = root.app.history.filter(step => step.profile !== entry.modelData)
            root.app.service.set(entry.modelData, [], undefined)
          }
          onActiveFocusChanged: if (!activeFocus) sure = false
        }
      }
    }
  }
  Label { theme: root.theme; text: root.app.t("settings.state"); strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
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
      hint: root.app.t("settings.profile.hint")
      last: true
      Label { theme: root.theme; strong: true; text: root.app.status && root.app.status.profile ? root.app.profileName(root.app.status.profile) : root.app.t("profile.all") }
    }
  }
}
