import QtQuick
import "Actions.js" as Actions

// Chooses what the selected control does.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property string control: app.selected
  readonly property bool wheel: control === "thumbwheel"
  readonly property var value: wheel ? null : app.button(control)
  readonly property bool gestures: value !== null && typeof value === "object"
  property string direction: "click"
  // An action that waits for its value to be typed.
  property var pending: null
  readonly property string current: gestures ? value[direction] || "none" : value || "default"
  readonly property bool overridden: app.profile !== ""
    && app.own(wheel ? ["thumbwheel"] : ["buttons", control]) !== undefined

  // Asks before the gestures are lost.
  property bool leaving: false
  readonly property string keptKey: app.profile + "/" + control
  // What would be lost, in words.
  readonly property var losses: gestures ? Actions.DIRECTIONS
    .filter(entry => entry.key !== "click" && (value[entry.key] || "none") !== "none")
    .map(entry => entry.name + ": " + Actions.name(value[entry.key])) : []

  onControlChanged: { direction = "click"; pending = null }
  onKeptKeyChanged: leaving = false
  onGesturesChanged: leaving = false
  onDirectionChanged: pending = null

  function choose(action) {
    pending = null
    if (gestures) app.change(["buttons", control], Object.assign({}, value, { [direction]: action }))
    else app.change(["buttons", control], action)
  }
  function useGestures(on) {
    if (on === gestures) { leaving = false; return }
    if (!on && losses.length > 0 && !leaving) { leaving = true; return }
    pending = null
    if (!on) app.kept = Object.assign({}, app.kept, { [keptKey]: value })
    // The click keeps the action the button had, unless the mouse handles it.
    app.change(["buttons", control], on
      ? Object.assign({}, app.kept[keptKey], { click: value === "default" ? "none" : value }) : value.click || "default")
  }
  function chooseWheel(choice) {
    const entry = Actions.THUMBWHEEL.find(entry => entry.value === choice)
    app.changeAll([{ path: ["thumbwheel", "left"], value: entry.left }, { path: ["thumbwheel", "right"], value: entry.right }])
  }

  Label {
    id: title
    theme: root.theme
    width: parent.width
    text: Actions.CONTROLS.find(entry => entry.key === root.control).name
    font.pixelSize: 20
    strong: true
  }
  Segments {
    id: mode
    visible: !root.wheel
    anchors { top: title.bottom; topMargin: 14 }
    width: parent.width
    theme: root.theme
    stretch: true
    name: "Tipo"
    options: [{ value: false, name: "Azione" }, { value: true, name: "Gesti" }]
    value: root.gestures
    onPicked: value => root.useGestures(value)
  }
  Flickable {
    id: list
    visible: !root.leaving
    // Wider than the lines by the focus frame around them.
    x: -5
    anchors { top: root.wheel ? title.bottom : mode.bottom; topMargin: 9; bottom: footer.top; bottomMargin: 5 }
    width: parent.width + 5
    clip: true
    contentHeight: column.height + 10
    // Scrolls down to an entry that opened below the edge.
    function reveal(item) {
      const end = column.y + item.y + item.height + 5
      if (end > contentY + height) contentY = end - height
    }
    boundsBehavior: Flickable.StopAtBounds
    Column {
      id: column
      x: 5
      y: 5
      width: list.width - 13
      spacing: 0

      Grid {
        id: cross
        visible: root.gestures
        width: parent.width
        columns: 3
        spacing: 8
        padding: 2
        Repeater {
          model: ["", "up", "", "left", "click", "right", "", "down", ""]
          Item {
            id: cell
            required property string modelData
            width: (cross.width - 20) / 3
            height: 66
            Control {
              visible: cell.modelData !== ""
              anchors.fill: parent
              theme: root.theme
              checked: root.direction === cell.modelData
              readonly property string action: root.gestures ? root.value[cell.modelData] || "none" : "none"
              name: visible ? Actions.DIRECTIONS.find(entry => entry.key === cell.modelData).name + ": " + Actions.name(action) : ""
              onClicked: root.direction = cell.modelData
              Raised {
                anchors.fill: parent
                theme: root.theme
                radius: 7
                depth: 3
                upper: root.theme.buttonTop
                lower: root.theme.buttonBottom
                outline: parent.checked ? root.theme.accent : "transparent"
              }
              Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                name: cell.modelData
                color: root.theme.accent
              }
              Label {
                anchors { left: parent.left; right: parent.right; margins: 4 }
                y: 27
                height: 34
                theme: root.theme
                text: Actions.name(parent.action)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
                maximumLineCount: 2
                lineHeight: 0.9
                font.pixelSize: 12
              }
            }
          }
        }
      }
      Label {
        visible: root.gestures
        theme: root.theme
        width: parent.width
        topPadding: 14
        bottomPadding: 4
        text: root.direction === "click" ? "Clic, senza muovere il mouse"
          : "Tieni premuto e muovi: " + Actions.DIRECTIONS.find(entry => entry.key === root.direction).name.toLowerCase()
        color: root.theme.quiet
        font.pixelSize: 13
      }

      Repeater {
        model: root.wheel ? Actions.THUMBWHEEL : []
        Choice {
          required property var modelData
          theme: root.theme
          width: column.width
          name: modelData.name
          checked: Actions.thumbwheel(root.app.effective(["thumbwheel"])) === modelData.value
          onClicked: root.chooseWheel(modelData.value)
        }
      }
      Repeater {
        // Only a whole button can be left to the mouse, not one gesture.
        model: root.wheel ? [] : Actions.LIST.filter(action => !root.gestures || action !== "default")
        Choice {
          required property string modelData
          theme: root.theme
          width: column.width
          name: Actions.name(modelData, modelData === "default" ? root.control : "")
            // The thumb has no name of its own for what the mouse does.
            + (modelData === "default" && Actions.DEFAULTS[root.control] !== Actions.NAMES.default ? " (predefinita)" : "")
          checked: root.current === modelData
          onClicked: root.choose(modelData)
        }
      }
      Repeater {
        model: root.wheel ? [] : Actions.WITH_VALUE
        Column {
          id: typed
          required property var modelData
          readonly property bool active: Actions.kind(root.current) === modelData.kind
          // Not the same object: the list hands out copies.
          readonly property bool open: root.pending !== null && root.pending.kind === modelData.kind
          width: column.width
          onHeightChanged: if (open) list.reveal(typed)
          Choice {
            theme: root.theme
            width: parent.width
            name: typed.modelData.name + (typed.active ? ": " + Actions.argument(root.current) : "")
            checked: typed.active
            onClicked: {
              root.pending = typed.modelData
              value.text = typed.active ? Actions.argument(root.current) : ""
              value.focusInput()
            }
          }
          Field {
            id: value
            visible: typed.open
            theme: root.theme
            width: parent.width
            name: typed.modelData.name
            hint: typed.modelData.hint
            onAccepted: text => root.choose(typed.modelData.kind + ":" + text)
          }
        }
      }
    }
  }
  Rectangle {
    // Where the list is, when it does not fit.
    visible: list.visible && list.contentHeight > list.height
    x: root.width - 3
    y: list.y + list.visibleArea.yPosition * list.height
    width: 3
    height: list.visibleArea.heightRatio * list.height
    radius: 2
    color: root.theme.line
  }
  Column {
    visible: root.leaving
    anchors { top: mode.bottom; topMargin: 20 }
    width: parent.width
    spacing: 12
    Label {
      theme: root.theme
      width: parent.width
      text: "Vuoi togliere i gesti?"
      strong: true
      font.pixelSize: 16
      wrapMode: Text.Wrap
    }
    Label {
      theme: root.theme
      width: parent.width
      wrapMode: Text.Wrap
      elide: Text.ElideNone
      text: "Resta solo il clic: " + Actions.name(root.gestures ? root.value.click || "default" : "default", root.control) + ".\nSi perdono:\n"
        + root.losses.map(line => "· " + line).join("\n")
    }
    PushButton {
      theme: root.theme
      width: parent.width
      primary: true
      name: "Tieni i gesti"
      onClicked: root.leaving = false
    }
    PushButton {
      theme: root.theme
      width: parent.width
      name: "Togli i gesti"
      onClicked: root.useGestures(false)
    }
  }
  Item {
    id: footer
    anchors.bottom: parent.bottom
    width: parent.width
    height: 40
    Label {
      anchors { left: parent.left; right: inherit.visible ? inherit.left : undo.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
      visible: !inherit.visible
      theme: root.theme
      text: "Vale subito"
      color: root.theme.quiet
      font.pixelSize: 12
    }
    PushButton {
      id: inherit
      visible: root.overridden
      theme: root.theme
      implicitHeight: 40
      name: "Come in Tutte"
      onClicked: root.app.change(root.wheel ? ["thumbwheel"] : ["buttons", root.control], undefined)
    }
    PushButton {
      id: undo
      anchors.right: parent.right
      theme: root.theme
      implicitHeight: 40
      enabled: root.app.history.length > 0
      name: "Annulla"
      onClicked: root.app.undo()
    }
  }
}
