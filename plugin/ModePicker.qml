import QtQuick
import qs.Commons
import qs.Commons as Commons

// One choice among a few, sunk into the panel with the chosen one raised.
Rectangle {
  id: root

  property var options: []
  property string value: ""
  signal picked(string value)

  readonly property int inset: Style.space(3)

  Relief { id: relief }

  implicitWidth: row.implicitWidth + inset * 2
  implicitHeight: row.implicitHeight + inset * 2
  radius: Style.space(9)
  color: relief.sunken
  border.width: 1
  border.color: relief.highlight

  Row {
    id: row
    anchors.centerIn: parent

    Repeater {
      model: root.options

      Rectangle {
        id: choice
        required property var modelData
        readonly property bool chosen: modelData.value === root.value

        implicitWidth: label.implicitWidth + Style.space(22)
        implicitHeight: label.implicitHeight + Style.space(14)
        radius: Style.space(7)
        color: area.containsMouse ? Util.alpha(relief.foreground, 0.08) : "transparent"

        Rectangle {
          anchors.fill: parent
          visible: choice.chosen
          radius: parent.radius
          gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Commons.Color.accent, 1.12) }
            GradientStop { position: 1; color: Qt.darker(Commons.Color.accent, 1.1) }
          }
        }

        Text {
          id: label
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: choice.modelData.label
          color: choice.chosen ? Commons.Color.background : relief.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (!choice.chosen) root.picked(choice.modelData.value)
        }
      }
    }
  }
}
