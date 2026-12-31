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
  readonly property color quiet: Util.alpha(foreground, 0.7)

  spacing: Style.space(12)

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
    width: root.width
    implicitHeight: Math.max(nameLabel.implicitHeight, valueLabel.implicitHeight)

    Label {
      id: nameLabel
      anchors.left: parent.left
      text: parent.label
      color: parent.strong ? root.foreground : root.quiet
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
      width: Style.space(104)
      height: Style.space(150)
      opacity: root.mouse ? 1 : 0.45
    }

    Column {
      width: parent.width - drawing.width - parent.spacing
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Label {
        width: parent.width
        text: root.mouse ? root.mouse.model : root.strings.t("missing.title")
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Label {
        visible: root.widget.battery !== null
        text: visible ? root.strings.t("percent").arg(root.widget.battery.percent) : ""
        color: root.widget.condition === "battery" ? root.foreground : root.widget.tone
        font.pixelSize: Style.font.subtitle * 2.2
        font.bold: true
      }
      Label {
        visible: root.widget.battery !== null
        width: parent.width
        readonly property string mark: root.widget.charging || root.widget.full ? "󱐋 " : root.widget.low ? "󰀦 " : ""
        text: visible ? mark + root.strings.t("state." + (root.widget.low ? "low" : root.widget.battery.state)) : ""
        color: root.widget.condition === "battery" ? root.foreground : root.widget.tone
      }
      Label {
        width: parent.width
        text: !root.mouse ? root.strings.t("missing.hint")
          : root.mouse.host ? root.strings.t("connection").arg(root.mouse.host) : ""
        visible: text !== ""
        color: root.quiet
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

    PanelSeparator { foreground: root.foreground }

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
      knobColor: Commons.Color.accent
      trackColor: Util.alpha(root.foreground, 0.2)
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
      ButtonGroup {
        id: modes
        anchors.right: parent.right
        foreground: root.foreground
        value: root.mouse && root.mouse.wheel ? root.mouse.wheel : ""
        options: ["ratchet", "smartshift", "free"].map(mode => ({ value: mode, label: root.strings.t("wheel." + mode) }))
        onChanged: mode => root.widget.send({ command: "set-wheel", mode: mode })
      }
    }

    PanelSeparator { foreground: root.foreground }

    Repeater {
      model: root.status ? root.status.controls : []
      Entry {
        required property var modelData
        label: root.strings.t("control." + modelData.key)
        value: root.widget.describe(modelData)
      }
    }
  }
}
