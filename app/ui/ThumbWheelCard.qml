import QtQuick
import "Actions.js" as Actions

// What the thumb wheel does.
Tile {
  id: root
  required property var app
  readonly property string choice: Actions.thumbwheel(root.app.effective(["thumbwheel"]))
  theme: app.theme
  title: root.app.t("scroll.thumb")
  icon: "sideways"
  // Two actions written by hand, which are none of the choices.
  note: choice === "custom" ? root.app.t("action.custom") : ""
  Grid {
    id: functions
    columns: 2
    spacing: 8
    width: parent.width
    height: swap.y - 6
    Repeater {
      model: root.app.wheelChoices
      Option {
        required property var modelData
        theme: root.theme
        name: modelData.name
        checked: root.choice === modelData.value
        width: (functions.width - 8) / 2
        height: (functions.height - 8) / 2
        onClicked: root.app.changeAll([{ path: ["thumbwheel", "left"], value: modelData.left }, { path: ["thumbwheel", "right"], value: modelData.right }])
      }
    }
  }
  Setting {
    id: swap
    anchors.bottom: parent.bottom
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
