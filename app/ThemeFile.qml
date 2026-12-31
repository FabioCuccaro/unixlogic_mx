import QtQuick
import Quickshell
import Quickshell.Io
import "ui"

// The colors of the active Omarchy theme, followed when it changes.
Theme {
  id: root

  function read(text) {
    const color = name => {
      const found = text.match(new RegExp("^" + name + "\\s*=\\s*[\"'](#[0-9a-fA-F]{6})[\"']", "m"))
      return found ? found[1] : undefined
    }
    background = color("background") ?? background
    foreground = color("foreground") ?? foreground
    accent = color("accent") ?? accent
    good = color("green") ?? color("color2") ?? good
    warning = color("yellow") ?? color("color3") ?? warning
    bad = color("red") ?? color("color1") ?? bad
  }

  property FileView file: FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/current/theme/colors.toml"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.read(text())
  }
}
