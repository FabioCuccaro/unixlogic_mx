import QtQuick
import "Actions.js" as Actions

FormPage {
  id: root
  title: "Scorrimento"
  caption: "Le due rotelle si regolano separatamente"
  marked: ["middle", "thumbwheel"]

  // The service writes 255 for a wheel that never turns free.
  readonly property int never: 255
  readonly property var threshold: app.effective(["wheel", "smartshift"])
  readonly property string mode: {
    const mode = app.effective(["wheel", "mode"])
    if (mode === "free") return "free"
    if (threshold !== undefined) return threshold === never ? "ratchet" : "smartshift"
    return app.mouse && app.mouse.wheel ? app.mouse.wheel : "smartshift"
  }
  function setMode(value) {
    const entries = [{ path: ["wheel", "mode"], value: value === "free" ? "free" : "ratchet" }]
    if (value === "ratchet") entries.push({ path: ["wheel", "smartshift"], value: never })
    if (value === "smartshift" && (threshold === undefined || threshold === never))
      entries.push({ path: ["wheel", "smartshift"], value: 10 })
    app.changeAll(entries)
  }

  Label { theme: root.theme; text: "Rotella principale"; strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: "Modalità"
      hint: ({ ratchet: "Sempre a scatti", smartshift: "A scatti, poi libera se la lanci", free: "Gira sempre senza scatti" })[root.mode]
      Segments {
        theme: root.theme
        name: "Modalità della rotella"
        options: [{ value: "ratchet", name: "Scatti" }, { value: "smartshift", name: "SmartShift" }, { value: "free", name: "Libera" }]
        value: root.mode
        onPicked: value => root.setMode(value)
      }
    }
    Item {
      width: parent.width
      height: 92
      opacity: root.mode === "smartshift" ? 1 : 0.45
      Label { y: 12; theme: root.theme; text: "Passaggio a libera"; strong: true }
      Label { y: 12; anchors.right: parent.right; theme: root.theme; text: Math.round(dial.shown); strong: true }
      Dial {
        id: dial
        y: 32
        width: parent.width
        theme: root.theme
        name: "Passaggio a libera"
        enabled: root.mode === "smartshift" && root.app.service.online
        from: 1
        to: 50
        value: root.threshold === undefined || root.threshold === root.never ? 10 : root.threshold
        onPicked: value => root.app.change(["wheel", "smartshift"], Math.round(value))
      }
      Label { y: 66; theme: root.theme; text: "Basta poco"; color: root.theme.quiet; font.pixelSize: 13 }
      Label { y: 66; anchors.right: parent.right; theme: root.theme; text: "Serve un colpo deciso"; color: root.theme.quiet; font.pixelSize: 13 }
    }
    Rectangle { width: parent.width; height: 1; color: root.theme.line }
    Setting {
      theme: root.theme
      last: true
      name: "Inverti direzione"
      hint: "La pagina segue il dito, come sul telefono"
      Toggle {
        theme: root.theme
        name: "Inverti la rotella principale"
        checked: root.app.effective(["wheel", "invert"]) === true
        onClicked: root.app.change(["wheel", "invert"], !checked)
      }
    }
  }
  Label { theme: root.theme; text: "Rotella del pollice"; strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: "Funzione"
      hint: "Che cosa fa quando la giri"
      Segments {
        theme: root.theme
        name: "Funzione della rotella del pollice"
        options: Actions.THUMBWHEEL
        value: Actions.thumbwheel(root.app.effective(["thumbwheel"]))
        onPicked: value => {
          const entry = Actions.THUMBWHEEL.find(entry => entry.value === value)
          root.app.changeAll([{ path: ["thumbwheel", "left"], value: entry.left }, { path: ["thumbwheel", "right"], value: entry.right }])
        }
      }
    }
    Setting {
      theme: root.theme
      last: true
      name: "Inverti direzione"
      hint: "Scambia i due versi"
      Toggle {
        theme: root.theme
        name: "Inverti la rotella del pollice"
        checked: root.app.effective(["thumbwheel", "invert"]) === true
        onClicked: root.app.change(["thumbwheel", "invert"], !checked)
      }
    }
  }
}
