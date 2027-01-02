import QtQuick

// Everything but the buttons, on cards that fill the window: three columns,
// two, or one. It scrolls when the cards need more room than there is.
Item {
  id: root
  required property var app
  readonly property int margin: app.narrow ? 12 : 24
  readonly property int gap: app.narrow ? 12 : 16
  readonly property real inner: width - 2 * margin
  readonly property var columns: inner >= 1040 ? [["pointer", "thumb"], ["wheel", "hosts"], ["mouse", "profiles", "state"]]
    : inner >= 660 ? [["mouse", "pointer", "thumb", "hosts"], ["wheel", "profiles", "state"]]
    : [["mouse", "pointer", "wheel", "thumb", "profiles", "hosts", "state"]]
  readonly property int profileRows: app.profiles.length + 1
  // The least height of each card, and its part of the room left over.
  readonly property var sizes: ({
    mouse: [150, 1], pointer: [270, 1], thumb: [276, 1], wheel: [430, 3], hosts: [178, 1],
    profiles: [66 + Math.min(4, profileRows) * 60, columns.length === 2 || profileRows > 4 ? 1 : 0], state: [266, 0]
  })
  readonly property var layout: {
    const top = app.narrow ? 12 : 0
    const cell = (inner - gap * (columns.length - 1)) / columns.length
    const needs = columns.map(keys => keys.reduce((sum, key) => sum + sizes[key][0], gap * (keys.length - 1)))
    const tall = Math.max(height - top - margin, ...needs)
    const places = {}
    columns.forEach((keys, column) => {
      const parts = keys.reduce((sum, key) => sum + sizes[key][1], 0)
      let y = top
      for (const key of keys) {
        const high = sizes[key][0] + (columns.length === 1 ? 0 : (tall - needs[column]) * sizes[key][1] / parts)
        places[key] = Qt.rect(margin + column * (cell + gap), y, cell, high)
        y += high + gap
      }
    })
    return { places: places, height: top + (columns.length === 1 ? needs[0] : tall) + margin }
  }

  // Puts a card in its place.
  component Place: Loader {
    required property string card
    readonly property rect area: root.layout.places[card]
    x: area.x
    y: area.y
    width: area.width
    height: area.height
  }

  Flickable {
    anchors.fill: parent
    contentHeight: root.layout.height
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    Place { card: "pointer"; sourceComponent: PointerCard { app: root.app } }
    Place { card: "thumb"; sourceComponent: ThumbWheelCard { app: root.app } }
    Place { card: "wheel"; sourceComponent: WheelCard { app: root.app } }
    Place { card: "hosts"; sourceComponent: HostsCard { app: root.app } }
    Place { card: "mouse"; sourceComponent: MouseCard { app: root.app } }
    Place { card: "profiles"; sourceComponent: ProfilesCard { app: root.app } }
    Place { card: "state"; sourceComponent: StateCard { app: root.app } }
  }
}
