import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// The original drawing, a copy of docs/interfaccia/mouse.svg, in the colors of
// the theme. The blurs are costly, so it is drawn once and kept as an image
// until the theme or the size changes.
Image {
  id: root

  property color background: Commons.Color.popups.background
  property color foreground: Commons.Color.popups.text

  // Tints in the file, as a percentage from the background to the foreground.
  readonly property var tints: ({
    "#363949": 17, "#45485c": 26, "#474a5e": 27, "#565a71": 36, "#777d9a": 56
  })
  readonly property bool light: background.hslLightness > foreground.hslLightness

  function tint(percent) {
    const color = Util.mix(background, foreground, percent / 100)
    // Without alpha, which Qt would write first and SVG would misread.
    return String(Qt.rgba(color.r, color.g, color.b, 1))
  }

  function themed(svg) {
    const colored = svg.replace(/#[0-9a-f]{6}/g, color => color in tints ? tint(tints[color]) : color)
    return light ? colored.replace(/opacity="1"/g, 'opacity="0.34"') : colored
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
