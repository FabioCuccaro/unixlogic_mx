import QtQuick

// A line of text, sent with Enter.
Well {
  id: root
  property string name
  property string hint
  property alias text: input.text
  signal accepted(string text)
  implicitHeight: 44
  radius: 12
  border { width: input.activeFocus ? 2 : 1; color: input.activeFocus ? theme.accent : theme.line }
  function focusInput() { input.forceActiveFocus() }
  TextInput {
    id: input
    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    activeFocusOnTab: true
    color: root.theme.foreground
    selectionColor: root.theme.accent
    selectedTextColor: root.theme.overAccent
    font { family: root.theme.font; pixelSize: 14 }
    Accessible.role: Accessible.EditableText
    Accessible.name: root.name
    onAccepted: if (text.trim() !== "") root.accepted(text.trim())
  }
  Label {
    anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
    visible: input.text === ""
    theme: root.theme
    text: root.hint
    color: root.theme.quiet
  }
}
