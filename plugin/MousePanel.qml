import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  required property var widget
  required property var strings

  readonly property var mouse: widget.mouse
  readonly property var status: widget.status
  readonly property color foreground: Commons.Color.popups.text
  // The order of the drawing, top to bottom.
  readonly property var order: ["middle", "top", "thumbwheel", "forward", "back", "thumb"]
  readonly property var controls: status
    ? status.controls.slice().sort((a, b) => order.indexOf(a.key) - order.indexOf(b.key)) : []

  spacing: Style.space(12)

  Relief { id: relief }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  // A name on one side and its value on the other.
  component Entry: Item {
    property string label
    property string value
    property bool strong: false
    // Empty for a line that only informs.
    property string control: ""
    width: root.width
    implicitHeight: Math.max(nameLabel.implicitHeight, valueLabel.implicitHeight)

    Rectangle {
      anchors { fill: parent; margins: -Style.space(4) }
      visible: area.containsMouse
      radius: Style.cornerRadius
      color: relief.line
    }
    MouseArea {
      id: area
      anchors { fill: parent; margins: -Style.space(4) }
      enabled: parent.control !== ""
      hoverEnabled: enabled
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.widget.openWindow(parent.control)
    }
    Label {
      id: nameLabel
      anchors.left: parent.left
      text: parent.label
      color: parent.strong ? root.foreground : relief.quiet
    }
    Label {
      id: valueLabel
      anchors.right: parent.right
      width: Math.min(implicitWidth, parent.width - nameLabel.implicitWidth - Style.space(16))
      text: parent.value
      font.bold: parent.strong
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(20)

    MouseDrawing {
      id: drawing
      width: Style.space(135)
      height: Style.space(180)
      opacity: root.mouse ? 1 : 0.45
    }

    Column {
      width: parent.width - drawing.width - parent.spacing
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Label {
        width: parent.width
        text: root.mouse ? root.mouse.model
          : root.strings.t(root.widget.online ? "missing.title" : "service.title")
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Row {
        visible: root.widget.battery !== null
        spacing: Style.space(3)
        topPadding: Style.space(4)
        bottomPadding: Style.space(4)
        Repeater {
          model: 4
          Rectangle {
            required property int index
            readonly property bool lit: root.widget.battery !== null && root.widget.battery.percent > index * 25
            width: Style.space(16)
            height: Style.space(24)
            radius: Style.space(2)
            color: !lit ? relief.line : root.widget.condition === "battery" ? root.foreground : root.widget.tone
          }
        }
      }
      Label {
        visible: root.widget.battery !== null
        width: parent.width
        readonly property string mark: root.widget.charging || root.widget.full ? "󱐋 " : root.widget.low ? "󰀦 " : ""
        text: visible ? mark + root.strings.t("state." + (root.widget.low ? "low" : root.widget.battery.state)) : ""
        color: root.widget.condition === "battery" ? root.foreground : root.widget.tone
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Label {
        width: parent.width
        visible: root.widget.battery !== null
        text: visible ? root.strings.t("about").arg(root.widget.battery.percent) : ""
        color: relief.quiet
        font.pixelSize: Style.font.bodySmall
      }
      Label {
        width: parent.width
        text: !root.widget.online ? root.strings.t(root.widget.installed ? "service.stopped" : "service.absent")
          : !root.mouse ? root.strings.t("missing.hint")
          : root.mouse.host ? root.strings.t("connection").arg(root.mouse.host) : ""
        visible: text !== ""
        color: relief.quiet
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
      }
    }
  }

  Label {
    width: parent.width
    text: root.widget.failure || (root.status && root.status.config_error ? root.status.config_error : "")
    visible: text !== ""
    color: Commons.Color.urgent
    wrapMode: Text.Wrap
    maximumLineCount: 6
    font.pixelSize: Style.font.bodySmall
  }

  Column {
    visible: root.mouse !== null
    width: parent.width
    spacing: Style.space(12)

    PanelSeparator { color: relief.line }

    Entry {
      strong: true
      label: root.strings.t("profile")
      value: root.status && root.status.profile
        ? root.strings.t("profile.automatic").arg(root.status.profile) : root.strings.t("profile.base")
    }

    Entry {
      strong: true
      visible: slider.visible
      label: root.strings.t("speed")
      value: root.strings.t("speed.value").arg(slider.rounded)
    }

    PanelSlider {
      id: slider
      readonly property var range: root.mouse ? root.mouse.dpi_range : null
      readonly property int rounded: range
        ? range.min + Math.round((liveValue - range.min) / range.step) * range.step : 0
      visible: !!range && !!root.mouse.dpi
      width: parent.width
      bar: root.widget.bar
      minimum: range ? range.min : 0
      maximum: range ? range.max : 1
      integer: true
      value: root.mouse && root.mouse.dpi ? root.mouse.dpi : 0
      fillColor: Commons.Color.accent
      knobColor: "#f2f4f8"
      trackColor: relief.sunken
      trackHeight: Style.space(8)
      knobSize: Style.space(20)
      onReleased: if (range) root.widget.send({ command: "set-dpi", value: rounded })
    }

    Item {
      visible: root.mouse !== null && !!root.mouse.wheel
      width: parent.width
      implicitHeight: modes.implicitHeight

      Label {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.strings.t("wheel")
      }
      ModePicker {
        id: modes
        anchors.right: parent.right
        value: root.mouse && root.mouse.wheel ? root.mouse.wheel : ""
        options: ["ratchet", "smartshift", "free"].map(mode => ({ value: mode, label: root.strings.t("wheel." + mode) }))
        onPicked: mode => root.widget.send({ command: "set-wheel", mode: mode })
      }
    }

    PanelSeparator { color: relief.line }

    Repeater {
      model: root.controls
      Entry {
        required property var modelData
        label: root.strings.t("control." + modelData.key)
        value: root.widget.describe(modelData)
        control: modelData.key
      }
    }
  }

  Button {
    visible: root.widget.online
    width: parent.width
    text: root.strings.t("window.open")
    bordered: true
    focusable: true
    foreground: root.foreground
    onClicked: root.widget.openWindow("")
  }
  Button {
    visible: !root.widget.installed
    width: parent.width
    text: root.strings.t("service.guide")
    bordered: true
    focusable: true
    foreground: root.foreground
    onClicked: {
      root.widget.close()
      Qt.openUrlExternally("https://github.com/FabioCuccaro/unixlogic_mx#install")
    }
  }
}
