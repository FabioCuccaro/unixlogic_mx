import QtQuick

// Everything at a glance. Each card leads to its page.
Item {
  id: root
  required property var app
  readonly property var theme: app.theme
  readonly property var mouse: app.mouse
  readonly property var battery: mouse && mouse.battery ? mouse.battery : null
  readonly property int margin: app.narrow ? 12 : 24
  readonly property int gap: app.narrow ? 12 : 16
  // Three columns, two, or one under the other.
  readonly property int columns: width >= 1100 ? 3 : width >= 560 ? 2 : 1
  readonly property real inner: width - 2 * margin
  readonly property real half: (inner - gap) / 2
  readonly property real third: 392
  // The height given to the mouse: what is left when there is room.
  readonly property real tall: columns === 3 ? Math.max(430, height - 24 - gap - 192) : mapped ? 420 : 318
  readonly property bool mapped: inner >= 700

  Flickable {
    anchors.fill: parent
    contentHeight: sheet.height
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    Item {
      id: sheet
      width: root.width
      height: profiles.y + profiles.height + root.margin

      Tile {
        id: buttons
        theme: root.theme
        title: root.app.t("page.buttons")
        link: root.app.t("home.open").arg(title)
        icon: "buttons"
        color: root.theme.tint(root.theme.accent)
        x: root.margin
        y: root.app.narrow ? 12 : 0
        width: root.columns === 3 ? root.inner - root.third - root.gap : root.inner
        height: root.tall
        onOpened: root.app.page = "buttons"
        function edit(key) { root.app.selected = key; root.app.page = "buttons" }
        ControlMap {
          visible: root.mapped
          anchors.fill: parent
          app: root.app
          onPicked: key => buttons.edit(key)
        }
        ControlList {
          visible: !root.mapped
          anchors { left: parent.left; right: parent.right; leftMargin: -8; rightMargin: -8 }
          app: root.app
          onPicked: key => buttons.edit(key)
        }
      }

      Surface {
        id: power
        theme: root.theme
        readonly property color tone: !root.battery ? root.theme.quiet : root.app.plugged ? root.theme.good
          : root.app.low ? root.theme.warning : root.theme.foreground
        color: !root.battery ? root.theme.card : root.theme.tint(tone)
        x: root.columns === 3 ? buttons.x + buttons.width + root.gap : root.margin
        y: root.columns === 3 ? 0 : buttons.y + buttons.height + root.gap
        width: root.columns === 3 ? root.third : root.columns === 2 ? root.half : root.inner
        height: root.columns === 2 ? 224 : 184
        Accessible.role: Accessible.Grouping
        Accessible.name: root.app.t("home.battery")
        readonly property bool stacked: width < 340
        Ring {
          id: ring
          theme: root.theme
          x: power.stacked ? (power.width - width) / 2 : 20
          y: power.stacked ? 16 : (power.height - height) / 2
          width: power.stacked ? 116 : 144
          height: width
          thickness: power.stacked ? 12 : 14
          color: power.tone
          share: root.battery ? root.battery.percent / 100 : 0
          Column {
            anchors.centerIn: parent
            Label {
              anchors.horizontalCenter: parent.horizontalCenter
              theme: root.theme
              text: root.battery ? root.battery.percent + "%" : "–"
              font.pixelSize: power.stacked ? 26 : 32
              strong: true
            }
            // The mouse only knows its charge in steps.
            Label { visible: root.battery !== null; anchors.horizontalCenter: parent.horizontalCenter; theme: root.theme; text: root.app.t("home.about"); color: root.theme.quiet; font.pixelSize: 13 }
          }
        }
        Column {
          x: power.stacked ? 12 : ring.x + ring.width + 22
          width: power.width - x - (power.stacked ? 12 : 16)
          y: power.stacked ? ring.y + ring.height + 12 : (power.height - height) / 2
          spacing: 6
          Row {
            x: power.stacked ? (parent.width - width) / 2 : 0
            spacing: 6
            Icon { visible: root.app.plugged; anchors.verticalCenter: parent.verticalCenter; name: "bolt"; color: power.tone }
            Label {
              theme: root.theme
              strong: true
              font.pixelSize: 17
              color: power.tone
              text: !root.app.service.online ? root.app.t("home.stopped") : !root.mouse ? root.app.t("home.away") : !root.battery ? root.app.t("home.unknown")
                : root.battery.state === "full" ? root.app.t("battery.full") : root.battery.state === "charging" ? root.app.t("home.charging")
                : root.app.low ? root.app.t("home.low") : root.app.t("home.discharging")
            }
          }
          Label {
            theme: root.theme
            width: parent.width
            horizontalAlignment: power.stacked ? Text.AlignHCenter : Text.AlignLeft
            wrapMode: Text.Wrap
            maximumLineCount: power.stacked ? 2 : 3
            color: root.theme.quiet
            visible: text !== ""
            text: !root.battery ? "" : root.battery.state === "full" ? root.app.t("home.full.hint")
              : root.battery.state === "charging" ? root.app.t("home.charging.hint") : root.app.low ? root.app.t("home.low.hint") : ""
          }
        }
      }

      Tile {
        id: pointer
        theme: root.theme
        title: root.app.t("page.pointer")
        link: root.app.t("home.open").arg(title)
        icon: "pointer"
        x: root.columns === 2 ? power.x + power.width + root.gap : power.x
        y: root.columns === 2 ? power.y : power.y + power.height + root.gap
        width: power.width
        height: root.columns === 3 ? root.tall - power.height - root.gap : 224
        onOpened: root.app.page = "pointer"
        Label {
          id: number
          theme: root.theme
          text: root.app.dpi
          font.pixelSize: root.columns === 3 ? 44 : 32
          strong: true
          Label {
            anchors { left: parent.right; leftMargin: 8; baseline: parent.baseline }
            theme: root.theme
            text: "DPI"
            color: root.theme.quiet
          }
        }
        SpeedBars {
          anchors { left: parent.left; right: parent.right; top: number.bottom; topMargin: 8; bottom: parent.bottom }
          app: root.app
        }
      }

      Tile {
        id: wheel
        theme: root.theme
        title: root.app.t("home.wheel")
        icon: "scroll"
        link: root.app.t("home.open").arg(root.app.t("page.scroll"))
        color: root.theme.tint(root.theme.warning)
        x: root.margin
        y: root.columns === 3 ? buttons.y + buttons.height + root.gap : pointer.y + pointer.height + root.gap
        width: root.columns === 3 ? (buttons.width - root.gap) / 2 : power.width
        height: 192
        onOpened: root.app.page = "scroll"
        readonly property bool smart: root.app.wheelMode === "smartshift"
        Label {
          id: mode
          theme: root.theme
          text: ({ ratchet: root.app.t("wheel.ratchet"), smartshift: root.app.t("wheel.smartshift"), free: root.app.t("wheel.free") })[root.app.wheelMode]
          font.pixelSize: 24
          strong: true
        }
        Label {
          visible: wheel.smart
          anchors { right: parent.right; baseline: mode.baseline }
          theme: root.theme
          text: root.app.t("home.threshold").arg(Math.round(threshold.shown))
        }
        Label {
          visible: !wheel.smart
          anchors { left: parent.left; right: parent.right; top: mode.bottom; topMargin: 12 }
          theme: root.theme
          wrapMode: Text.Wrap
          text: root.app.wheelMode === "free" ? root.app.t("home.free") : root.app.t("home.ratchet")
          color: root.theme.quiet
        }
        Dial {
          id: threshold
          visible: wheel.smart
          anchors { left: parent.left; right: parent.right; top: mode.bottom; topMargin: 12 }
          theme: root.theme
          name: root.app.t("wheel.threshold")
          enabled: root.app.service.online
          from: 1
          to: 50
          value: root.app.wheelThreshold
          onPicked: value => root.app.change(["wheel", "smartshift"], value)
        }
        Label { visible: wheel.smart; anchors { left: parent.left; top: threshold.bottom; topMargin: 8 } theme: root.theme; text: root.app.t("wheel.light"); color: root.theme.quiet; font.pixelSize: 13 }
        Label { visible: wheel.smart; anchors { right: parent.right; top: threshold.bottom; topMargin: 8 } theme: root.theme; text: root.app.t("home.firm"); color: root.theme.quiet; font.pixelSize: 13 }
      }

      Tile {
        id: hosts
        theme: root.theme
        title: root.app.t("page.hosts")
        link: root.app.t("home.open").arg(title)
        icon: "hosts"
        x: root.columns === 1 ? root.margin : wheel.x + wheel.width + root.gap
        y: root.columns === 1 ? wheel.y + wheel.height + root.gap : wheel.y
        width: wheel.width
        height: 192
        onOpened: root.app.page = "hosts"
        readonly property int current: root.mouse && root.mouse.host ? root.mouse.host : 0
        Row {
          id: boxes
          width: parent.width
          spacing: 8
          Repeater {
            model: 3
            Surface {
              id: box
              required property int index
              readonly property bool current: hosts.current === index + 1
              theme: root.theme
              width: (boxes.width - 16) / 3
              height: 72
              radius: 12
              color: current ? root.theme.accent : root.theme.button
              Column {
                anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                Label { theme: root.theme; text: box.index + 1; strong: true; font.pixelSize: 20; color: box.current ? root.theme.overAccent : root.theme.foreground }
                Label { theme: root.theme; width: parent.width; font.pixelSize: 12; text: box.current ? root.app.t("home.this") : hosts.current ? root.app.t("home.other") : "–"; color: box.current ? root.theme.overAccent : root.theme.quiet }
              }
            }
          }
        }
        Label {
          anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
          theme: root.theme
          text: root.app.t("home.switch")
          color: root.theme.quiet
          font.pixelSize: 13
        }
      }

      Tile {
        id: profiles
        theme: root.theme
        title: root.app.t("home.profiles")
        icon: "profiles"
        link: root.app.t("home.manage")
        x: root.columns === 3 ? pointer.x : root.margin
        y: root.columns === 3 ? wheel.y : hosts.y + hosts.height + root.gap
        width: root.columns === 3 ? root.third : root.inner
        height: root.columns === 3 ? 192 : 66 + Math.max(1, rows.count) * 40
        onOpened: root.app.page = "settings"
        Flickable {
          // Wider than the rows by the focus frame around them.
          anchors { fill: parent; margins: -5 }
          clip: true
          contentHeight: lines.height + 10
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          Column {
            id: lines
            x: 5
            y: 5
            width: parent.width - 10
            Repeater {
              id: rows
              model: [""].concat(root.app.profiles)
              Control {
                id: row
                required property string modelData
                readonly property int count: root.app.differences(modelData)
                theme: root.theme
                name: root.app.t("home.profile").arg(title.text)
                width: parent.width
                height: 40
                onClicked: { root.app.profile = modelData; root.app.page = "buttons" }
                Label {
                  id: title
                  width: Math.min(implicitWidth, parent.width * 0.55)
                  anchors.verticalCenter: parent.verticalCenter
                  theme: root.theme
                  text: row.modelData === "" ? root.app.t("profile.all") : root.app.profileName(row.modelData)
                  strong: true
                  color: row.hovered ? root.theme.accent : root.theme.foreground
                }
                Label {
                  anchors { left: title.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
                  horizontalAlignment: Text.AlignRight
                  theme: root.theme
                  color: root.theme.quiet
                  font.pixelSize: 13
                  text: row.modelData === "" ? root.app.t("home.base") : row.count === 0 ? root.app.t("home.same")
                    : row.count === 1 ? root.app.t("home.difference") : root.app.t("home.differences").arg(row.count)
                }
              }
            }
          }
        }
      }
    }
  }
}
