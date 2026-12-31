import QtQuick

// The original drawing in the colors of the theme. Its blurs are costly, so it
// becomes an image, drawn again only when the theme or the size changes.
Item {
  id: root
  required property var theme
  // Written by Main, which reads the file once.
  property string svg
  // Controls to circle.
  property var marked: []
  // Where each control is in the drawing: center, size and rotation.
  readonly property var places: ({
    middle: { x: 243, y: 116, width: 42, height: 116, turn: 0 },
    top: { x: 243, y: 209, width: 38, height: 60, turn: 0 },
    thumbwheel: { x: 149, y: 242, width: 46, height: 92, turn: -3 },
    forward: { x: 110, y: 221, width: 30, height: 64, turn: -5 },
    back: { x: 115, y: 276, width: 30, height: 64, turn: -6 },
    thumb: { x: 60, y: 284, width: 56, height: 56, turn: 0 }
  })
  readonly property real unit: width / 360
  implicitHeight: width * 480 / 360

  function center(key) { return Qt.point(places[key].x * unit, places[key].y * unit) }

  readonly property var tints: ({
    "#363949": 0.17, "#45485c": 0.26, "#474a5e": 0.27, "#565a71": 0.36, "#777d9a": 0.56
  })
  function themed() {
    // A wider frame than the mouse, or its shadow would be cut.
    const framed = svg.replace('viewBox="0 0 360 480"', 'viewBox="-30 -40 420 560"')
      .replace('width="360" height="480"', 'width="420" height="560"')
    const colored = framed.replace(/#[0-9a-f]{6}/g, color => color in tints
      ? String(theme.mix(theme.background, theme.foreground, tints[color])) : color)
    return theme.light ? colored.replace(/opacity="1"/g, 'opacity="0.34"') : colored
  }

  Image {
    x: -30 * root.unit
    y: -40 * root.unit
    width: 420 * root.unit
    height: 560 * root.unit
    asynchronous: true
    retainWhileLoading: true
    sourceSize { width: Math.round(width); height: Math.round(height) }
    source: root.svg === "" ? "" : "data:image/svg+xml;utf8," + encodeURIComponent(root.themed())
    Accessible.role: Accessible.Graphic
    Accessible.name: "Disegno del mouse visto dall'alto"
  }
  Repeater {
    model: root.marked
    Rectangle {
      required property string modelData
      readonly property var place: root.places[modelData]
      width: place.width * root.unit
      height: place.height * root.unit
      x: place.x * root.unit - width / 2
      y: place.y * root.unit - height / 2
      rotation: place.turn
      radius: width / 2
      color: "transparent"
      border { width: 3; color: root.theme.accent }
    }
  }
}
