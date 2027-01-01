import QtQuick
import qs.Commons

// One choice among a few, one above the other, in a bed that shows the panel.
Rectangle {
  id: root

  property var options: []
  property string value: ""
  signal picked(string value)

  readonly property int inset: Style.space(3)

  Tones { id: tones }

  implicitHeight: column.implicitHeight + inset * 2
  radius: Style.space(12)
  color: tones.background

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.inset }

    Repeater {
      model: root.options

      Rectangle {
        id: choice
        required property var modelData
        readonly property bool chosen: modelData.value === root.value

        width: column.width
        implicitHeight: label.implicitHeight + Style.space(12)
        radius: Style.space(9)
        color: chosen ? tones.accent : area.containsMouse ? tones.button : "transparent"

        Text {
          id: label
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: choice.modelData.label
          color: choice.chosen ? tones.overAccent : tones.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: choice.chosen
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
