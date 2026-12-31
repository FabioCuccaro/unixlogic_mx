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
  readonly property var centers: ({
    middle: [214, 112], top: [214, 192], thumbwheel: [119, 226],
    forward: [93, 276], back: [81, 312], thumb: [74, 372]
  })
  readonly property real unit: width / 360
  implicitHeight: width * 480 / 360

  function center(key) { return Qt.point(centers[key][0] * unit, centers[key][1] * unit) }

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
      readonly property point at: root.center(modelData)
      readonly property bool wheel: modelData === "middle" || modelData === "thumbwheel"
      width: 54 * root.unit
      height: (modelData === "middle" ? 126 : wheel ? 82 : 54) * root.unit
      x: at.x - width / 2
      y: at.y - height / 2
      rotation: modelData === "thumbwheel" ? 8 : 0
      radius: width / 2
      color: "transparent"
      border { width: 3; color: root.theme.accent }
    }
  }
}
