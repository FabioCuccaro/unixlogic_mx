import QtQuick
import qs.Commons
import qs.Commons as Commons

// The tones of the panel, made from the theme's own colors as
// docs/INTERFACCIA.md describes them for the window.
QtObject {
  readonly property color background: Commons.Color.popups.background
  readonly property color foreground: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property bool light: background.hslLightness > foreground.hslLightness
  // Dark text on a pale accent, white on a deep one.
  readonly property color overAccent: accent.hslLightness <= 0.58 ? Qt.rgba(1, 1, 1, 1)
    : light ? Qt.rgba(0, 0, 0, 1) : background

  readonly property color card: Util.mix(background, foreground, 0.07)
  readonly property color button: Util.mix(background, foreground, 0.14)
  readonly property color line: Util.mix(background, foreground, 0.2)
  readonly property color quiet: Util.mix(background, foreground, 0.8)

  // A card that belongs to a color.
  function tint(color) { return Util.mix(background, color, 0.13) }
}
