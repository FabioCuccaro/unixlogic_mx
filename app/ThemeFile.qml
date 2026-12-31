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

  readonly property string current: Quickshell.env("HOME") + "/.local/state/omarchy/current"

  property FileView file: FileView {
    path: root.current + "/theme/colors.toml"
    onLoaded: root.read(text())
  }
  // Omarchy replaces the whole theme folder, which a watch on the colors would
  // lose, and then writes the name of the new theme here.
  property FileView name: FileView {
    path: root.current + "/theme.name"
    watchChanges: true
    onFileChanged: { reload(); root.file.reload() }
  }
}
