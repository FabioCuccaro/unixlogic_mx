import QtQuick
import qs.Commons
import qs.Commons as Commons

// Depth, as docs/INTERFACCIA.md describes it, from the theme's own colors.
QtObject {
  readonly property color background: Commons.Color.popups.background
  readonly property color foreground: Commons.Color.popups.text
  readonly property bool light: background.hslLightness > foreground.hslLightness

  readonly property color sunken: Util.mix(background, Qt.rgba(0, 0, 0, 1), light ? 0.12 : 0.34)
  readonly property color highlight: Qt.rgba(1, 1, 1, light ? 0.85 : 0.09)
  readonly property color quiet: Util.mix(background, foreground, 0.8)
  readonly property color line: Util.mix(background, foreground, 0.26)
}
