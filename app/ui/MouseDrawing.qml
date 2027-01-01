import QtQuick

// The original drawing in the colors of the theme, as an image that is
// drawn again only when the theme, the size or the marked controls change.
Item {
  id: root
  required property var theme
  // For screen readers.
  property string name
  // Written by Main, which reads the file once.
  property string svg
  // Controls to show in the accent color.
  property var marked: []
  // Where each control is in the drawing: center and width.
  readonly property var places: ({
    middle: { x: 240, y: 98, width: 20 }, top: { x: 264, y: 180, width: 20 },
    thumbwheel: { x: 179, y: 229, width: 34 }, forward: { x: 144, y: 214, width: 16 },
    back: { x: 158, y: 268, width: 16 }, thumb: { x: 62, y: 290, width: 24 }
  })
  readonly property real unit: width / 360
  implicitHeight: width * 480 / 360

  function center(key) { return Qt.point(places[key].x * unit, places[key].y * unit) }

  // The colors in the file, as shares of the foreground over the background.
  readonly property var tints: ({
    "#21222e": 0.04, "#2b2c3b": 0.1, "#2e303f": 0.12, "#363949": 0.17, "#3b3e4f": 0.2,
    "#4c5064": 0.3, "#595e75": 0.38, "#6d728e": 0.5, "#9ba4c7": 0.78
  })
  function themed() {
    let text = svg
    for (const key of marked) {
      // The control itself and the ribs on it.
      text = text.replace(new RegExp('<g id="' + key + '".*'), group => group
        .replace(/#9ba4c7/g, String(theme.accent)).replace(/#4c5064/g, String(theme.background)))
    }
    return text.replace(/#[0-9a-f]{6}/g, color => color in tints
      ? String(theme.mix(theme.background, theme.foreground, tints[color])) : color)
  }

  Image {
    anchors.fill: parent
    asynchronous: true
    retainWhileLoading: true
    sourceSize { width: Math.round(width); height: Math.round(height) }
    source: root.svg === "" ? "" : "data:image/svg+xml;utf8," + encodeURIComponent(root.themed())
    Accessible.role: Accessible.Graphic
    Accessible.name: root.name
  }
}
