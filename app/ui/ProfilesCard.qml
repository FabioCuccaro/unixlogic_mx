import QtQuick

// The profiles, to choose the one in view or to remove one.
Tile {
  id: root
  required property var app
  theme: app.theme
  title: root.app.t("home.profiles")
  icon: "profiles"
  Flickable {
    // Wider than the rows by the focus frame around them.
    anchors { fill: parent; margins: -5 }
    clip: true
    contentHeight: lines.height + 10
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    Column {
      id: lines
      x: 5
      y: 5
      width: parent.width - 10
      Repeater {
        model: [""].concat(root.app.profiles)
        Item {
          id: row
          required property string modelData
          readonly property bool base: modelData === ""
          readonly property int count: root.app.differences(modelData)
          readonly property string title: base ? root.app.t("profile.all") : root.app.profileName(modelData)
          width: lines.width
          height: 60
          Control {
            id: open
            theme: root.theme
            name: root.app.t("home.profile").arg(row.title)
            role: Accessible.RadioButton
            checked: root.app.profile === row.modelData
            width: (remove.visible ? remove.x - 12 : row.width)
            height: 59
            onClicked: root.app.profile = row.modelData
            Column {
              anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
              spacing: 2
              Label { theme: root.theme; width: parent.width; text: row.title; strong: true; color: open.checked || open.hovered ? root.theme.accent : root.theme.foreground }
              Label {
                theme: root.theme
                width: parent.width
                color: root.theme.quiet
                font.pixelSize: 13
                // The window classes, as the name alone may not tell them.
                text: row.base ? root.app.t("home.base") : (row.count === 0 ? root.app.t("home.same")
                  : row.count === 1 ? root.app.t("home.difference") : root.app.t("home.differences").arg(row.count))
                  + " · " + root.app.classes(row.modelData).join(", ")
              }
            }
          }
          PushButton {
            id: remove
            // Asks once more, because a removed profile does not come back.
            property bool sure: false
            visible: !row.base
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            implicitHeight: 40
            theme: root.theme
            name: sure ? root.app.t("settings.confirm") : root.app.t("settings.remove")
            enabled: root.app.service.online
            onClicked: {
              if (!sure) { sure = true; return }
              root.app.history = root.app.history.filter(step => step.profile !== row.modelData)
              root.app.service.set(row.modelData, [], undefined)
            }
            onActiveFocusChanged: if (!activeFocus) sure = false
          }
          Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: root.theme.line
          }
        }
      }
    }
  }
}
