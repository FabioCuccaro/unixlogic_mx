import QtQuick

// The original line drawing in the colors of the theme, as an image that is
// drawn again only when the theme, the size or the marked controls change.
Item {
  id: root
  required property var theme
  // Written by Main, which reads the file once.
  property string svg
  // Controls to show in the accent color.
  property var marked: []
  // Where each control is in the drawing: center and width.
  readonly property var places: ({
    middle: { x: 243, y: 115, width: 28 }, top: { x: 243, y: 215, width: 22 },
    thumbwheel: { x: 150, y: 236, width: 34 }, forward: { x: 112, y: 225, width: 14 },
    back: { x: 118, y: 280, width: 14 }, thumb: { x: 59, y: 288, width: 26 }
  })
  readonly property real unit: width / 360
  implicitHeight: width * 480 / 360

  function center(key) { return Qt.point(places[key].x * unit, places[key].y * unit) }

  // The colors in the file: the inside, the thin lines and the strong ones.
  readonly property var tints: ({ "#262734": 0.07, "#7e84a2": 0.6, "#acb5dc": 0.88 })
  function themed() {
    let text = svg
    for (const key of marked) {
      text = text.replace(new RegExp('<g id="' + key + '".*'), group => group
        .replace("#262734", String(theme.mix(theme.background, theme.accent, 0.35)))
        .replace("#acb5dc", String(theme.accent)))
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
    Accessible.name: "Disegno del mouse visto dall'alto"
  }
}
