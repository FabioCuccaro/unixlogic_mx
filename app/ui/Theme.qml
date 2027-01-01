import QtQuick

// The colors of the theme and the tones made from them, as
// docs/INTERFACCIA.md describes them.
QtObject {
  property color background: "#1a1b26"
  property color foreground: "#c0caf5"
  property color accent: "#7aa2f7"
  property color good: "#9ece6a"
  property color warning: "#e0af68"
  property color bad: "#f7768e"
  property string font: "monospace"

  readonly property bool light: background.hslLightness > foreground.hslLightness
  readonly property color white: Qt.rgba(1, 1, 1, 1)
  readonly property color black: Qt.rgba(0, 0, 0, 1)
  readonly property color overAccent: accent.hslLightness > 0.58 ? mix(black, background, light ? 0 : 1) : white

  readonly property color side: mix(background, foreground, 0.04)
  readonly property color card: mix(background, foreground, 0.07)
  readonly property color button: mix(background, foreground, 0.14)
  readonly property color line: mix(background, foreground, 0.2)
  readonly property color trace: mix(background, foreground, 0.5)
  readonly property color quiet: mix(background, foreground, 0.8)

  function mix(from, to, amount) {
    return Qt.rgba(from.r + (to.r - from.r) * amount, from.g + (to.g - from.g) * amount,
                   from.b + (to.b - from.b) * amount, 1)
  }
  // A card that belongs to a color.
  function tint(color) { return mix(background, color, 0.13) }
}
