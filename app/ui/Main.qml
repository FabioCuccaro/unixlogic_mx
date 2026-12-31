import QtQuick

// The whole window, with no dependency on Quickshell or Omarchy: `service` and
// `theme` come from outside, so it also runs with made-up data.
FocusScope {
  id: root
  required property var service
  required property var theme
  // The text of mouse.svg, also from outside: plain QML may not read files.
  property string drawing: ""

  // The applications open now, as { app, name }: the class of the window and a
  // name to show, which may be empty.
  property var applications: []

  property string page: "buttons"
  // Empty for the settings of every application.
  property string profile: ""
  property string selected: "thumb"
  property var history: []
  // The gestures of buttons turned to a single action, to give them back.
  property var kept: ({})

  readonly property bool narrow: width < 1080
  readonly property var pages: [
    { key: "buttons", name: "Pulsanti" }, { key: "pointer", name: "Puntamento" },
    { key: "scroll", name: "Scorrimento" }, { key: "hosts", name: "Easy-Switch" },
    { key: "settings", name: "Impostazioni" }
  ]
  readonly property bool perApp: page === "buttons" || page === "pointer" || page === "scroll"
  readonly property var config: service.config || ({})
  readonly property var profiles: Object.keys(config.profiles || {})
  readonly property var status: service.online ? service.status : null
  readonly property var mouse: status && status.mouse ? status.mouse : null
  readonly property string problem: !service.online ? "Il servizio non risponde. Le modifiche non sono possibili."
    : service.failure || (status && status.config_error) || (!mouse ? "Mouse scollegato: le modifiche valgono da quando torna." : "")

  onProfilesChanged: if (profile !== "" && profiles.indexOf(profile) < 0) profile = ""

  function lookup(from, path) {
    let value = from
    for (const key of path) {
      if (value === undefined || value === null || typeof value !== "object") return undefined
      value = value[key]
    }
    return value
  }
  // What the profile in view says, without the base settings.
  function own(path) {
    return profile === "" ? lookup(config, path) : lookup(config, ["profiles", profile].concat(path))
  }
  // What holds for the profile in view.
  function effective(path) {
    const value = own(path)
    return value === undefined ? lookup(config, path) : value
  }
  function button(key) {
    const value = effective(["buttons", key])
    return value === undefined ? "default" : value
  }

  function change(path, value) { changeAll([{ path: path, value: value }]) }
  // Several entries that are undone together.
  function changeAll(entries) {
    if (!service.online) return
    const before = entries.map(entry => ({ path: entry.path, value: own(entry.path) }))
    history = history.concat([{ profile: profile, entries: before }]).slice(-50)
    for (const entry of entries) service.set(profile, entry.path, entry.value)
  }
  function undo() {
    if (history.length === 0 || !service.online) return
    const last = history[history.length - 1]
    history = history.slice(0, -1)
    for (const entry of last.entries) service.set(last.profile, entry.path, entry.value)
  }
  function addProfile(app) {
    let name = profileOf(app)
    if (name === "") {
      name = slug(app)
      for (let next = 2; profiles.indexOf(name) >= 0; next++) name = slug(app) + "-" + next
      service.set(name, ["apps"], [app])
    }
    profile = name
  }
  function slug(app) { return app.toLowerCase().replace(/[^a-z0-9_-]+/g, "-") }
  function classes(profile) { return lookup(config, ["profiles", profile, "apps"]) || [] }
  // The profile that already has this window class; empty if none.
  function profileOf(app) {
    return profiles.find(name => classes(name).some(other => other.toLowerCase() === app.toLowerCase())) || ""
  }
  // A name to read for a window class, such as org.telegram.desktop.
  function appName(app) {
    const open = applications.find(entry => entry.app.toLowerCase() === app.toLowerCase())
    if (open && open.name) return open.name
    // Web applications of the browsers: brave-web.whatsapp.com__-Default.
    const site = app.match(/^[a-z]+-(?:www\.|web\.)?([^_]+)\.[a-z]+__/i)
    let name = site ? site[1] : app
    const parts = name.split(".")
    if (parts.length > 2) {
      if (/^(desktop|app|client)$/i.test(parts[parts.length - 1])) parts.pop()
      name = parts[parts.length - 1]
    }
    name = name.replace(/[-_]+/g, " ").trim() || app
    return name.charAt(0).toUpperCase() + name.slice(1)
  }
  function profileName(profile) {
    const app = classes(profile)[0]
    // A name written by hand in the file is kept.
    if (app && profile.replace(/-[0-9]+$/, "") === slug(app).replace(/-[0-9]+$/, "")) return appName(app)
    return profile.charAt(0).toUpperCase() + profile.slice(1)
  }

  Connections {
    target: root.service
    // The button pressed on the real mouse, once the service reports it.
    function onPressed(key) { if (root.page === "buttons") root.selected = key }
    ignoreUnknownSignals: true
  }
  Shortcut { sequences: [StandardKey.Undo]; onActivated: root.undo() }

  Rectangle { anchors.fill: parent; color: root.theme.background }

  Header {
    id: header
    z: 2
    app: root
    width: parent.width
    onAdding: x => { addition.panelX = x; addition.show() }
  }
  Rectangle {
    id: notice
    visible: root.problem !== ""
    anchors { top: header.bottom; left: parent.left; right: parent.right }
    height: visible ? message.implicitHeight + 20 : 0
    color: root.theme.mix(root.theme.background, root.service.online && !root.service.failure ? root.theme.warning : root.theme.bad, 0.22)
    Label {
      id: message
      anchors { left: parent.left; right: retry.visible ? retry.left : parent.right; verticalCenter: parent.verticalCenter; margins: 20 }
      theme: root.theme
      text: root.problem
      wrapMode: Text.Wrap
      maximumLineCount: 4
    }
    PushButton {
      id: retry
      visible: !root.service.online
      anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
      implicitHeight: 32
      theme: root.theme
      name: "Riavvia il servizio"
      onClicked: root.service.restart()
    }
  }
  Navigation {
    id: navigation
    z: 1
    app: root
    anchors { top: notice.bottom; left: parent.left }
    width: root.narrow ? parent.width : 200
    height: root.narrow ? 56 : parent.height - y
  }
  Loader {
    anchors {
      top: root.narrow ? navigation.bottom : notice.bottom
      left: root.narrow ? parent.left : navigation.right
      right: parent.right
      bottom: parent.bottom
    }
    sourceComponent: ({ buttons: buttonsPage, pointer: pointerPage, scroll: scrollPage,
                        hosts: hostsPage, settings: settingsPage })[root.page]
  }
  AddProfile {
    id: addition
    z: 3
    app: root
    anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
  }
  Component { id: buttonsPage; ButtonsPage { app: root } }
  Component { id: pointerPage; PointerPage { app: root } }
  Component { id: scrollPage; ScrollPage { app: root } }
  Component { id: hostsPage; HostsPage { app: root } }
  Component { id: settingsPage; SettingsPage { app: root } }
}
