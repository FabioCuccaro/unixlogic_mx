import QtQuick

// Colors and depth, as docs/INTERFACCIA.md describes them.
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

  readonly property color cardTop: light ? mix(background, white, 0.45) : mix(background, foreground, 0.09)
  readonly property color cardBottom: light ? mix(background, white, 0.25) : mix(background, foreground, 0.05)
  readonly property color buttonTop: light ? mix(background, white, 0.85) : mix(background, foreground, 0.17)
  readonly property color buttonBottom: light ? mix(background, white, 0.45) : mix(background, foreground, 0.09)
  readonly property color sunken: mix(background, black, light ? 0.12 : 0.34)
  readonly property color highlight: Qt.rgba(1, 1, 1, light ? 0.85 : 0.09)
  readonly property real shadow: light ? 0.19 : 0.55
  readonly property color quiet: mix(background, foreground, 0.8)
  readonly property color line: mix(background, foreground, 0.26)
  readonly property color glow: mix(background, foreground, 0.2)

  function mix(from, to, amount) {
    return Qt.rgba(from.r + (to.r - from.r) * amount, from.g + (to.g - from.g) * amount,
                   from.b + (to.b - from.b) * amount, 1)
  }
}
