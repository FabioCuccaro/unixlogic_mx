import QtQuick

// How the main wheel turns.
Tile {
  id: root
  required property var app
  readonly property bool smart: app.wheelMode === "smartshift"
  theme: app.theme
  title: root.app.t("scroll.main")
  icon: "scroll"

  function setMode(value) {
    const entries = [{ path: ["wheel", "mode"], value: value === "free" ? "free" : "ratchet" }]
    if (value === "ratchet") entries.push({ path: ["wheel", "smartshift"], value: app.never })
    if (value === "smartshift" && (app.smartshift === undefined || app.smartshift === app.never))
      entries.push({ path: ["wheel", "smartshift"], value: 10 })
    app.changeAll(entries)
  }

  Column {
    id: modes
    width: parent.width
    height: threshold.y - 14
    spacing: 8
    Repeater {
      model: ["ratchet", "smartshift", "free"]
      Option {
        required property string modelData
        theme: root.theme
        name: root.app.t("wheel." + modelData)
        hint: root.app.t("scroll." + modelData)
        checked: root.app.wheelMode === modelData
        width: modes.width
        height: (modes.height - 16) / 3
        onClicked: root.setMode(modelData)
      }
    }
  }
  Item {
    id: threshold
    anchors { bottom: invert.top; bottomMargin: 6 }
    width: parent.width
    height: 92
    opacity: root.smart ? 1 : 0.45
    Label { y: 8; theme: root.theme; text: root.app.t("wheel.threshold"); strong: true }
    Label { y: 8; anchors.right: parent.right; theme: root.theme; text: Math.round(dial.shown); strong: true }
    Dial {
      id: dial
      y: 30
      width: parent.width
      theme: root.theme
      name: root.app.t("wheel.threshold")
      opacity: 1 // the whole line is dimmed
      enabled: root.smart && root.app.service.online
      from: 1
      to: 50
      value: root.app.wheelThreshold
      onPicked: value => root.app.change(["wheel", "smartshift"], Math.round(value))
    }
    Label { y: 66; theme: root.theme; text: root.app.t("wheel.light"); color: root.theme.quiet; font.pixelSize: 13 }
    Label { y: 66; anchors.right: parent.right; theme: root.theme; text: root.app.t("scroll.firm"); color: root.theme.quiet; font.pixelSize: 13 }
  }
  Setting {
    id: invert
    anchors.bottom: parent.bottom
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
