import QtQuick

// Stands in for unixlogicd: same data, no mouse and no socket.
QtObject {
  id: root
  property bool online: true
  property string failure: ""
  property string file: "~/.config/unixlogic/config.toml"
  property var status: ({
    mouse: { model: "MX Master 3S", battery: { percent: 50, state: "charging" }, dpi: 1000,
             dpi_range: { min: 200, max: 8000, step: 50 }, wheel: "smartshift", host: 1 },
    profile: null, config_error: null, controls: []
  })
  property var config: ({
    buttons: { forward: "volume-up", back: "volume-down",
               thumb: { click: "menu", left: "workspace-previous", right: "workspace-next", up: "key:SUPER+F" } },
    profiles: { chromium: { apps: ["chromium"], buttons: { forward: "default", back: "default" } } }
  })
  signal pressed(string key)

  function set(profile, path, value) {
    const next = JSON.parse(JSON.stringify(config))
    const keys = (profile ? ["profiles", profile] : []).concat(path)
    let table = next
    for (const key of keys.slice(0, -1)) {
      if (table[key] === undefined) table[key] = {}
      table = table[key]
    }
    if (value === undefined) delete table[keys[keys.length - 1]]
    else table[keys[keys.length - 1]] = value
    config = next
  }
  function reload() {}
  function restart() { online = true }
  function openFile() {}
}
