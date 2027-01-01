import QtQuick

// Chooses the application of a new profile: one with a window open, or a class
// typed by hand for the others.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  property bool open: false
  property real panelX: 0

  readonly property string typed: input.text.trim()
  // Open applications that match what is typed, without those that have a profile.
  readonly property var found: {
    const words = typed.toLowerCase()
    return app.applications
      .map(entry => ({ app: entry.app, name: entry.name || app.appName(entry.app) }))
      .filter(entry => app.profileOf(entry.app) === "")
      .filter(entry => (entry.name + " " + entry.app).toLowerCase().indexOf(words) >= 0)
      .sort((a, b) => a.name.localeCompare(b.name))
  }
  readonly property bool known: app.applications.some(entry => entry.app.toLowerCase() === typed.toLowerCase())
  // What Enter adds.
  readonly property string choice: known || found.length !== 1 ? typed : found[0].app

  function show() { input.text = ""; open = true; input.focusInput() }
  function close() { open = false }
  function add(name) { app.addProfile(name); close() }

  visible: open
  enabled: open
  Keys.onEscapePressed: close()

  MouseArea { anchors.fill: parent; onClicked: root.close(); onWheel: event => event.accepted = true }
  Surface {
    theme: root.theme
    x: Math.max(12, Math.min(root.panelX, root.width - width - 12))
    y: 8
    width: Math.min(360, root.width - 24)
    height: Math.min(column.height + 32, root.height - 20)
    outline: root.theme.line
    color: root.theme.background
    MouseArea { anchors.fill: parent }
    Flickable {
      // Leaves room for the focus frame.
      anchors { fill: parent; margins: 10 }
      clip: true
      contentHeight: column.height + 12
      boundsBehavior: Flickable.StopAtBounds
      Column {
        id: column
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 10
        Field {
          id: input
          theme: root.theme
          width: parent.width
          name: "Classe della finestra"
          hint: "Cerca, o scrivi la classe"
          onAccepted: root.add(root.choice)
        }
        Label {
          theme: root.theme
          width: parent.width
          visible: root.typed !== ""
          wrapMode: Text.Wrap
          elide: Text.ElideNone
          font.pixelSize: 13
          readonly property bool unsure: !root.known && root.found.length !== 1
          color: unsure ? root.theme.warning : root.theme.quiet
          text: unsure ? "Nessuna finestra aperta ha la classe \"" + root.typed + "\". Se non è esatta, il profilo non si attiverà mai. Invio lo aggiunge lo stesso."
            : "Invio aggiunge " + root.choice
        }
        Label { theme: root.theme; width: parent.width; text: "Applicazioni aperte"; strong: true; font.pixelSize: 16 }
        Column {
          width: parent.width
          Repeater {
            model: root.found
            Control {
              id: line
              required property var modelData
              theme: root.theme
              name: modelData.name
              width: parent.width
              height: 50
              onClicked: root.add(modelData.app)
              Column {
                anchors { left: parent.left; right: parent.right; margins: 8; verticalCenter: parent.verticalCenter }
                Label { theme: root.theme; width: parent.width; text: line.modelData.name; strong: true }
                Label { theme: root.theme; width: parent.width; text: line.modelData.app; color: root.theme.quiet; font.pixelSize: 12 }
              }
              Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 1
                color: root.theme.line
              }
            }
          }
          Label {
            visible: root.found.length === 0
            theme: root.theme
            width: parent.width
            text: root.typed === "" ? "Nessuna senza profilo" : "Nessuna corrisponde"
            color: root.theme.quiet
          }
        }
      }
    }
  }
}
