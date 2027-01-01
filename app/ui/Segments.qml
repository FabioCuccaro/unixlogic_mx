import QtQuick

// One choice out of a few. `options` is a list of { value, name }.
Well {
  id: root
  property var options: []
  property var value
  property string name
  // Shares the width instead of using what the names need.
  property bool stretch: false
  signal picked(var value)
  implicitWidth: row.implicitWidth + 6
  implicitHeight: 48
  Row {
    id: row
    x: 3
    y: 3
    spacing: 2
    Repeater {
      model: root.options
      Control {
        id: option
        required property var modelData
        theme: root.theme
        name: modelData.name
        role: Accessible.RadioButton
        checked: root.value === modelData.value
        width: root.stretch ? (root.width - 6 - 2 * (root.options.length - 1)) / root.options.length
                            : metrics.width + 28
        height: 42
        onClicked: root.picked(modelData.value)
        Surface {
          anchors.fill: parent
          theme: root.theme
          radius: 11
          color: option.checked ? root.theme.accent : option.hovered ? root.theme.button : "transparent"
        }
        // The width of the strong text, so that choosing moves nothing.
        TextMetrics { id: metrics; font { family: root.theme.font; pixelSize: 14; bold: true } text: option.name }
        Label {
          id: text
          anchors.centerIn: parent
          theme: root.theme
          text: option.name
          strong: option.checked
          color: option.checked ? root.theme.overAccent : root.theme.foreground
        }
      }
    }
  }
}
