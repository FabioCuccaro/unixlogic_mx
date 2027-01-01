import QtQuick
import "Actions.js" as Actions

FormPage {
  id: root
  caption: root.app.t("scroll.caption")
  marked: ["middle", "thumbwheel"]

  function setMode(value) {
    const entries = [{ path: ["wheel", "mode"], value: value === "free" ? "free" : "ratchet" }]
    if (value === "ratchet") entries.push({ path: ["wheel", "smartshift"], value: app.never })
    if (value === "smartshift" && (app.smartshift === undefined || app.smartshift === app.never))
      entries.push({ path: ["wheel", "smartshift"], value: 10 })
    app.changeAll(entries)
  }

  Label { theme: root.theme; text: root.app.t("scroll.main"); strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: root.app.t("scroll.mode")
      hint: ({ ratchet: root.app.t("scroll.ratchet"), smartshift: root.app.t("scroll.smartshift"), free: root.app.t("scroll.free") })[root.app.wheelMode]
      Segments {
        theme: root.theme
        name: root.app.t("scroll.mode.label")
        options: [{ value: "ratchet", name: root.app.t("wheel.ratchet") }, { value: "smartshift", name: root.app.t("wheel.smartshift") }, { value: "free", name: root.app.t("wheel.free") }]
        value: root.app.wheelMode
        onPicked: value => root.setMode(value)
      }
    }
    Item {
      width: parent.width
      height: 92
      opacity: root.app.wheelMode === "smartshift" ? 1 : 0.45
      Label { y: 12; theme: root.theme; text: root.app.t("wheel.threshold"); strong: true }
      Label { y: 12; anchors.right: parent.right; theme: root.theme; text: Math.round(dial.shown); strong: true }
      Dial {
        id: dial
        y: 32
        width: parent.width
        theme: root.theme
        name: root.app.t("wheel.threshold")
        opacity: 1 // the whole line is dimmed
        enabled: root.app.wheelMode === "smartshift" && root.app.service.online
        from: 1
        to: 50
        value: root.app.wheelThreshold
        onPicked: value => root.app.change(["wheel", "smartshift"], Math.round(value))
      }
      Label { y: 66; theme: root.theme; text: root.app.t("wheel.light"); color: root.theme.quiet; font.pixelSize: 13 }
      Label { y: 66; anchors.right: parent.right; theme: root.theme; text: root.app.t("scroll.firm"); color: root.theme.quiet; font.pixelSize: 13 }
    }
    Rectangle { width: parent.width; height: 1; color: root.theme.line }
    Setting {
      theme: root.theme
      last: true
      name: root.app.t("scroll.invert")
      hint: root.app.t("scroll.invert.hint")
      Toggle {
        theme: root.theme
        name: root.app.t("scroll.invert.main")
        checked: root.app.effective(["wheel", "invert"]) === true
        onClicked: root.app.change(["wheel", "invert"], !checked)
      }
    }
  }
  Label { theme: root.theme; text: root.app.t("scroll.thumb"); strong: true; font.pixelSize: 16; color: root.theme.accent }
  Card {
    theme: root.theme
    Setting {
      theme: root.theme
      name: root.app.t("scroll.function")
      hint: root.app.t("scroll.function.hint")
      Segments {
        theme: root.theme
        name: root.app.t("scroll.function.label")
        options: root.app.wheelChoices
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
      name: root.app.t("scroll.invert")
      hint: root.app.t("scroll.swap")
      Toggle {
        theme: root.theme
        name: root.app.t("scroll.invert.thumb")
        checked: root.app.effective(["thumbwheel", "invert"]) === true
        onClicked: root.app.change(["thumbwheel", "invert"], !checked)
      }
    }
  }
}
