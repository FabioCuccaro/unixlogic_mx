import QtQuick
import Quickshell
import Quickshell.Wayland

// The applications with a window open now: their class, as Hyprland reports it
// to the service, and the name people know them by.
QtObject {
  readonly property var list: {
    const found = {}
    for (const window of ToplevelManager.toplevels.values) {
      const app = window.appId
      if (!app || /quickshell/i.test(app) || found[app.toLowerCase()]) continue
      const entry = DesktopEntries.heuristicLookup(app)
      found[app.toLowerCase()] = { app: app, name: entry ? entry.name : "" }
    }
    return Object.values(found)
  }
}
