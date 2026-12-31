import QtQuick

FormPage {
  id: root
  title: "Impostazioni"
  caption: "I colori seguono il tema di Omarchy"

  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: "File di configurazione"
      hint: root.app.service.file || "Non disponibile"
      last: true
      Row {
        spacing: 10
        PushButton { theme: root.theme; name: "Apri"; enabled: root.app.service.file !== ""; onClicked: root.app.service.openFile() }
        PushButton { theme: root.theme; name: "Rileggi"; enabled: root.app.service.online; onClicked: root.app.service.reload() }
      }
    }
  }
  Label { theme: root.theme; text: "Profili"; strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      visible: root.app.profiles.length === 0
      theme: root.theme
      last: true
      name: "Nessun profilo"
      hint: "Aggiungine uno con il + in alto, nella pagina Pulsanti"
    }
    Repeater {
      model: root.app.profiles
      Setting {
        id: entry
        required property string modelData
        required property int index
        theme: root.theme
        name: modelData
        hint: (root.app.lookup(root.app.config, ["profiles", modelData, "apps"]) || []).join(", ")
        last: index === root.app.profiles.length - 1
        PushButton {
          // Asks once more, because a removed profile does not come back.
          property bool sure: false
          theme: root.theme
          name: sure ? "Conferma" : "Rimuovi"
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
  Label { theme: root.theme; text: "Stato"; strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: "Servizio"
      hint: "Parla con il mouse ed esegue le azioni"
      Label {
        theme: root.theme
        strong: true
        text: root.app.service.online ? "✓ Attivo" : "Fermo"
        color: root.app.service.online ? root.theme.good : root.theme.bad
      }
    }
    Setting {
      theme: root.theme
      name: "Profilo in uso adesso"
      hint: "Cambia da solo con la finestra attiva"
      last: true
      Label { theme: root.theme; strong: true; text: root.app.status && root.app.status.profile ? root.app.status.profile : "Tutte" }
    }
  }
}
