import QtQuick
import "Actions.js" as Actions

// The whole window, with no dependency on Quickshell or Omarchy: `service` and
// `theme` come from outside, so it also runs with made-up data.
FocusScope {
  id: root
  required property var service
  required property var theme
  // The text of mouse.svg, also from outside: plain QML may not read files.
  property string drawing: ""
  // The texts by key, in the language of the user: a file of app/i18n.
  property var words: ({})

  // The applications open now, as { app, name }: the class of the window and a
  // name to show, which may be empty.
  property var applications: []

  property string page: "home"
  // Empty for the settings of every application.
  property string profile: ""
  property string selected: "thumb"
  property var history: []
  // The gestures of buttons turned to a single action, to give them back.
  property var kept: ({})

  readonly property bool narrow: width < 1080
  readonly property var pages: ["home", "buttons", "pointer", "scroll", "hosts", "settings"]
    .map(key => ({ key: key, name: t("page." + key) }))
  readonly property bool perApp: page === "buttons" || page === "pointer" || page === "scroll"
  readonly property var config: service.config || ({})
  readonly property var profiles: Object.keys(config.profiles || {})
  readonly property var status: service.online ? service.status : null
  readonly property var mouse: status && status.mouse ? status.mouse : null
  readonly property string problem: !service.online ? root.t("notice.service")
    : service.failure || (status && status.config_error) || (!mouse ? root.t("notice.mouse") : "")

  readonly property var battery: mouse && mouse.battery ? mouse.battery : null
  readonly property bool plugged: battery !== null && (battery.state === "charging" || battery.state === "full")
  readonly property bool low: battery !== null && battery.state === "discharging" && battery.percent <= 15

  // Without an entry in the file the mouse keeps its own speed.
  readonly property int dpi: effective(["pointer", "dpi"]) ?? (mouse && mouse.dpi ? mouse.dpi : 1000)
  // The service writes 255 for a wheel that never turns free.
  readonly property int never: 255
  readonly property var smartshift: effective(["wheel", "smartshift"])
  readonly property int wheelThreshold: smartshift === undefined || smartshift === never ? 10 : smartshift
  readonly property string wheelMode: {
    const mode = effective(["wheel", "mode"])
    if (mode === "free") return "free"
    if (smartshift !== undefined) return smartshift === never ? "ratchet" : "smartshift"
    return mouse && mouse.wheel ? mouse.wheel : "smartshift"
  }

  // The first page sums up the settings of every application.
  onPageChanged: if (page === "home") profile = ""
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

  // The text for a key of app/i18n, or the key itself if it is missing.
  function t(key) { return words[key] || key }

  function controlName(key) { return t("control." + key) }
  function directionName(key) { return t("direction." + key) }
  // An action of the file; with `control`, the default one says what the mouse does.
  function actionName(action, control) {
    if (action === "default" && control) return t("default." + control)
    if (Actions.LIST.indexOf(action) >= 0) return t("action." + action)
    const argument = Actions.argument(action)
    switch (Actions.kind(action)) {
      case "workspace": return t("action.workspace").arg(argument)
      case "menu": return t("action.menu-page").arg(argument)
      default: return argument
    }
  }
  // What a control does, in words.
  function describe(key) {
    if (key === "thumbwheel") {
      const choice = Actions.thumbwheel(effective(["thumbwheel"]))
      return choice === "scroll" ? t("default.thumbwheel") : choice === "custom" ? t("action.custom") : t("thumbwheel." + choice)
    }
    const value = button(key)
    return typeof value === "string" ? actionName(value, key) : t("action.gestures")
  }
  // What the thumb wheel can do, to choose from.
  readonly property var wheelChoices: Actions.THUMBWHEEL
    .map(entry => Object.assign({ name: t("thumbwheel." + entry.value) }, entry))

  // How many things a profile does in its own way.
  function differences(profile) {
    if (profile === "") return 0
    const table = lookup(config, ["profiles", profile]) || {}
    return Object.keys(table.buttons || {}).length
      + ["pointer", "wheel", "thumbwheel"].filter(key => Object.keys(table[key] || {}).length > 0).length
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
    x: root.narrow ? 0 : navigation.width
    width: parent.width - x
    onAdding: x => { addition.panelX = header.x + x; addition.show() }
  }
  Rectangle {
    id: notice
    visible: root.problem !== ""
    anchors { top: header.bottom; left: header.left; right: parent.right; leftMargin: root.narrow ? 0 : 24; rightMargin: root.narrow ? 0 : 24 }
    radius: root.narrow ? 0 : 14
    height: visible ? Math.max(message.implicitHeight, retry.visible ? 36 : 0) + 20 : 0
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
      implicitHeight: 36
      theme: root.theme
      name: root.t("notice.restart")
      onClicked: root.service.restart()
    }
  }
  Navigation {
    id: navigation
    z: 2
    app: root
    y: root.narrow ? notice.y + notice.height : 0
    width: root.narrow ? parent.width : 80
    height: root.narrow ? 56 : parent.height - y
  }
  Loader {
    anchors {
      top: root.narrow ? navigation.bottom : notice.bottom
      topMargin: !root.narrow && notice.visible ? 16 : 0
      left: root.narrow ? parent.left : navigation.right
      right: parent.right
      bottom: parent.bottom
    }
    sourceComponent: ({ home: homePage, buttons: buttonsPage, pointer: pointerPage, scroll: scrollPage,
                        hosts: hostsPage, settings: settingsPage })[root.page]
  }
  AddProfile {
    id: addition
    z: 3
    app: root
    anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
  }
  Component { id: homePage; HomePage { app: root } }
  Component { id: buttonsPage; ButtonsPage { app: root } }
  Component { id: pointerPage; PointerPage { app: root } }
  Component { id: scrollPage; ScrollPage { app: root } }
  Component { id: hostsPage; HostsPage { app: root } }
  Component { id: settingsPage; SettingsPage { app: root } }
}
