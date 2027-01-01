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
  readonly property var battery: widget.battery
  // The order of the drawing, top to bottom.
  readonly property var order: ["middle", "top", "thumbwheel", "forward", "back", "thumb"]
  readonly property var controls: status
    ? status.controls.slice().sort((a, b) => order.indexOf(a.key) - order.indexOf(b.key)) : []

  // For screens where the panel would not fit at its full height.
  property bool compact: false

  readonly property bool hasSpeed: mouse !== null && !!mouse.dpi_range && !!mouse.dpi
  readonly property bool hasWheel: mouse !== null && !!mouse.wheel

  spacing: Style.space(10)

  Tones { id: tones }

  component Label: Text {
    textFormat: Text.PlainText
    color: tones.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  // A flat rounded area. Depth comes from the tone alone.
  component Card: Rectangle {
    default property alias content: body.data
    property real padding: Style.space(root.compact ? 12 : 16)
    radius: Style.space(18)
    color: tones.card
    implicitHeight: body.childrenRect.height + padding * 2
    Item {
      id: body
      anchors { fill: parent; margins: parent.padding }
    }
  }

  // A button of the mouse and what it does. Leads to it in the window.
  component Entry: Item {
    id: entry
    property string label
    property string value
    property string control
    width: parent.width
    implicitHeight: nameLabel.implicitHeight + Style.space(root.compact ? 5 : 10)

    Rectangle {
      anchors { fill: parent; leftMargin: -Style.space(8); rightMargin: -Style.space(8) }
      visible: area.containsMouse
      radius: Style.space(8)
      color: tones.button
    }
    MouseArea {
      id: area
      anchors { fill: parent; leftMargin: -Style.space(8); rightMargin: -Style.space(8) }
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.widget.openWindow(entry.control)
    }
    Label {
      id: nameLabel
      anchors { left: parent.left; verticalCenter: parent.verticalCenter }
      text: entry.label
      color: tones.quiet
    }
    Label {
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      width: Math.min(implicitWidth, parent.width - nameLabel.implicitWidth - Style.space(16))
      text: entry.value
      font.bold: true
    }
  }

  // A full-width button, filled because it is the way on from here.
  component Way: Rectangle {
    id: way
    property alias text: button.text
    signal taken()
    width: root.width
    implicitHeight: Style.space(44)
    radius: Style.space(14)
    color: tones.accent
    Button {
      id: button
      anchors.fill: parent
      focusable: true
      foreground: tones.overAccent
      onClicked: way.taken()
    }
  }

  Card {
    width: parent.width
    color: ["battery", "missing"].indexOf(root.widget.condition) >= 0
      ? tones.card : tones.tint(root.widget.tone)

    MouseDrawing {
      id: drawing
      width: Style.space(135)
      height: Style.space(180)
      background: tones.background
      foreground: tones.foreground
      opacity: root.mouse ? 1 : 0.45
    }

    Column {
      anchors { left: drawing.right; leftMargin: Style.space(20); right: parent.right; verticalCenter: drawing.verticalCenter }
      spacing: Style.space(8)

      Label {
        width: parent.width
        text: root.mouse ? root.mouse.model
          : root.strings.t(root.widget.online ? "missing.title" : "service.title")
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Ring {
        visible: root.battery !== null
        width: Style.space(92)
        height: width
        thickness: Style.space(9)
        share: root.battery ? root.battery.percent / 100 : 0
        color: root.widget.condition === "battery" ? tones.foreground : root.widget.tone
        track: tones.line
        Column {
          anchors.centerIn: parent
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.battery ? root.strings.t("percent").arg(root.battery.percent) : ""
            font.pixelSize: Math.round(Style.font.subtitle * 1.25)
            font.bold: true
          }
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.strings.t("about")
            color: tones.quiet
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
      Label {
        visible: root.battery !== null
        width: parent.width
        readonly property string mark: root.widget.charging || root.widget.full ? "󱐋 " : root.widget.low ? "󰀦 " : ""
        text: visible ? mark + root.strings.t("state." + (root.widget.low ? "low" : root.battery.state)) : ""
        color: root.widget.condition === "battery" ? tones.foreground : root.widget.tone
        font.bold: true
      }
      Label {
        width: parent.width
        text: !root.widget.online ? root.strings.t(root.widget.installed ? "service.stopped" : "service.absent")
          : !root.mouse ? root.strings.t("missing.hint")
          : root.mouse.host ? root.strings.t("connection").arg(root.mouse.host) : ""
        visible: text !== ""
        color: tones.quiet
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
      }
    }
  }

  Card {
    visible: trouble.text !== ""
    width: parent.width
    color: tones.tint(Commons.Color.urgent)
    Label {
      id: trouble
      width: parent.width
      text: root.widget.failure || (root.status && root.status.config_error ? root.status.config_error : "")
      color: Commons.Color.urgent
      wrapMode: Text.Wrap
      maximumLineCount: 6
      font.pixelSize: Style.font.bodySmall
    }
  }

  Row {
    id: pair
    visible: root.hasSpeed || root.hasWheel
    width: parent.width
    spacing: root.spacing
    readonly property real share: root.hasSpeed && root.hasWheel ? (width - spacing) / 2 : width
    readonly property real tallest: Math.max(root.hasSpeed ? speed.implicitHeight : 0, root.hasWheel ? wheel.implicitHeight : 0)

    Card {
      id: speed
      visible: root.hasSpeed
      width: pair.share
      height: pair.tallest

      Column {
        width: parent.width
        spacing: Style.space(16)
        Label { text: root.strings.t("speed"); color: tones.quiet }
        Row {
          spacing: Style.space(6)
          Label {
            id: number
            text: slider.rounded
            font.pixelSize: Math.round(Style.font.subtitle * 1.9)
            font.bold: true
          }
          Label { anchors.baseline: number.baseline; text: root.strings.t("speed.unit"); color: tones.quiet }
        }
        PanelSlider {
          id: slider
          readonly property var range: root.mouse ? root.mouse.dpi_range : null
          readonly property int rounded: range
            ? range.min + Math.round((liveValue - range.min) / range.step) * range.step : 0
          // The shell keeps half a knob free at both ends: start the track under the text.
          x: -knobSize / 2
          width: parent.width + knobSize
          bar: root.widget.bar
          minimum: range ? range.min : 0
          maximum: range ? range.max : 1
          integer: true
          step: range ? range.step : 1
          // The speed just asked for, shown until the mouse reports it: without
          // it the knob would jump back to the old one for a moment.
          property int asked: 0
          readonly property int reported: root.mouse && root.mouse.dpi ? root.mouse.dpi : 0
          value: asked || reported
          onReportedChanged: if (reported === asked) asked = 0
          fillColor: tones.accent
          knobColor: tones.foreground
          trackColor: tones.line
          trackHeight: Style.space(6)
          knobSize: Style.space(20)
          onReleased: {
            if (!range) return
            const speed = rounded
            root.widget.send({ command: "set-dpi", value: speed })
            asked = speed === reported ? 0 : speed
            patience.restart()
          }
          Timer { id: patience; interval: 2000; onTriggered: slider.asked = 0 }
          Connections {
            target: root.widget
            function onFailureChanged() { if (root.widget.failure !== "") slider.asked = 0 }
          }
        }
      }
    }

    Card {
      id: wheel
      visible: root.hasWheel
      width: pair.share
      height: pair.tallest
      color: tones.tint(Commons.Color.warning)

      Column {
        width: parent.width
        spacing: Style.space(10)
        Label { text: root.strings.t("wheel"); color: tones.quiet }
        ModePicker {
          width: parent.width
          value: root.mouse && root.mouse.wheel ? root.mouse.wheel : ""
          options: ["ratchet", "smartshift", "free"].map(mode => ({ value: mode, label: root.strings.t("wheel." + mode) }))
          onPicked: mode => root.widget.send({ command: "set-wheel", mode: mode })
        }
      }
    }
  }

  Card {
    visible: root.mouse !== null
    width: parent.width

    Column {
      width: parent.width
      Item {
        width: parent.width
        implicitHeight: profile.implicitHeight + Style.space(8)
        Label { id: profile; text: root.strings.t("profile"); color: tones.quiet }
        Label {
          anchors.right: parent.right
          width: Math.min(implicitWidth, parent.width - profile.implicitWidth - Style.space(16))
          text: root.status && root.status.profile
            ? root.strings.t("profile.automatic").arg(root.status.profile) : root.strings.t("profile.base")
          color: tones.accent
          font.bold: true
        }
      }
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
  }

  Way {
    visible: root.widget.online
    text: root.strings.t("window.open")
    onTaken: root.widget.openWindow("")
  }
  Way {
    visible: !root.widget.installed
    text: root.strings.t("service.guide")
    onTaken: {
      root.widget.close()
      Qt.openUrlExternally("https://github.com/FabioCuccaro/unixlogic_mx#install")
    }
  }
}
