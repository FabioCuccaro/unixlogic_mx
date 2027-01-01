import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// The original drawing, a copy of docs/interfaccia/mouse.svg, in the colors of
// the theme. Kept as an image until the theme or the size changes.
Image {
  id: root

  property color background: Commons.Color.popups.background
  property color foreground: Commons.Color.popups.text

  // Tints in the file, as a percentage from the background to the foreground.
  readonly property var tints: ({
    "#21222e": 4, "#2b2c3b": 10, "#2e303f": 12, "#363949": 17, "#3b3e4f": 20,
    "#4c5064": 30, "#595e75": 38, "#6d728e": 50, "#9ba4c7": 78
  })

  function tint(percent) {
    const color = Util.mix(background, foreground, percent / 100)
    // Without alpha, which Qt would write first and SVG would misread.
    return String(Qt.rgba(color.r, color.g, color.b, 1))
  }

  function themed(svg) {
    return svg.replace(/#[0-9a-f]{6}/g, color => color in tints ? tint(tints[color]) : color)
  }

  FileView {
    id: file
    path: Qt.resolvedUrl("mouse.svg")
    blockLoading: true
  }

  fillMode: Image.PreserveAspectFit
  asynchronous: true
  sourceSize.width: width
  sourceSize.height: height
  source: "data:image/svg+xml;utf8," + encodeURIComponent(themed(file.text()))
}
