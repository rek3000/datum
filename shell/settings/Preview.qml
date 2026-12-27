import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Appearance preview: the desktop drawn small (1/7 of a 1920 x 1080
// screen), following the settings as they change: mode (the whole window
// follows it), typeface, bar side, grid, workspace numeral and tiles.
// A schematic, not a capture: tiles are boxes with their real layout.
Rectangle {
  id: root
  readonly property real k: 0.14
  readonly property bool side: Theme.barSide === "left"
  readonly property real barH: side ? 0 : Math.round(40 * k)
  readonly property real barW: side ? Math.round(56 * k) : 0
  readonly property real margin: Math.round(48 * k)
  readonly property real gutter: Math.round(24 * k)
  readonly property real x0: barW + margin
  readonly property real y0: barH + Math.round(40 * k)
  readonly property real colW: Math.round(Math.min(640, (1920 - (56 * side + 48) - 48 - 24) * 0.42) * k)
  width: Math.round(1920 * k); height: Math.round(1080 * k)
  color: Theme.paper
  clip: true
  // The screen's edge, over the bar.
  Rectangle { z: 10; anchors.fill: parent; color: "transparent"; border.width: Theme.hairline; border.color: Theme.ink }

  // Grid crosses every 96 px.
  Canvas {
    anchors.fill: parent
    visible: Settings.value("desktop.grid")
    property color tone: Theme.inkMuted
    onToneChanged: requestPaint()
    Component.onCompleted: requestPaint()
    Connections { target: root; function onSideChanged() { parent.requestPaint(); } }
    onPaint: {
      const c = getContext("2d"); c.reset();
      c.fillStyle = tone;
      for (let x = root.x0; x < width; x += 96 * root.k)
        for (let y = root.y0; y < height; y += 96 * root.k) { c.fillRect(Math.round(x) - 1, Math.round(y), 3, 1); c.fillRect(Math.round(x), Math.round(y) - 1, 1, 3); }
    }
  }

  // Bar: a strip on top, or a column on the left.
  Rectangle {
    width: root.side ? root.barW : root.width; height: root.side ? root.height : root.barH
    color: Theme.paper
    Rectangle { visible: !root.side; anchors.bottom: parent.bottom; width: parent.width; height: Theme.hairline; color: Theme.ink }
    Rectangle { visible: root.side; anchors.right: parent.right; width: Theme.hairline; height: parent.height; color: Theme.ink }
    // Workspace blocks: the first is the current one (red).
    Grid {
      x: root.side ? 2 : 22; y: root.side ? 22 : 2
      columns: root.side ? 1 : 5; spacing: 2
      Repeater { model: 3; Rectangle { width: root.side ? root.barW - 4 : 6; height: root.side ? 8 : root.barH - 4; color: index === 0 ? Theme.signal : Theme.inkFaint } }
    }
    // Read-outs and clock, as a line of ink.
    Rectangle {
      visible: !root.side
      anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
      width: 40; height: 2; color: Theme.ink
    }
  }

  // A tile frame: ink border and a header strip with a short title line,
  // like Tile.qml (33 px header at full size).
  component Frame: Rectangle {
    color: Theme.paper; border.width: Theme.hairline; border.color: Theme.ink
    readonly property real head: Math.round(33 * root.k)
    Rectangle { x: 3; y: Math.round(parent.head / 2); width: 22; height: 1; color: Theme.ink }
    Rectangle { y: parent.head; width: parent.width; height: Theme.hairline; color: Theme.ink }
  }

  // Workspace numeral, right of the tiles: same size rule as NumeralTile.
  Frame {
    id: num
    visible: Settings.numeral
    x: root.x0 + root.colW + root.gutter; y: root.y0
    width: root.width - x - root.margin; height: root.height - y - root.margin
    Item {
      id: area
      y: num.head + 1; width: parent.width; height: parent.height - num.head - 2
      clip: true
      Text {
        readonly property real px: Math.min(area.height * 0.72, area.width * 0.78)
        text: "01"; color: Theme.ink
        font.family: Theme.display; font.weight: Font.Medium
        font.pixelSize: px; font.letterSpacing: -px * 0.06
        x: -px * 0.03; y: area.height - height * 0.86
      }
    }
  }

  // Tiles at their real sizes (scaled): the clock tile is 202 px, plus
  // 110 for System and 88 for Sun path; Now playing is 205 px and shows
  // only while something plays.
  Column {
    x: root.x0; y: root.y0; spacing: root.gutter
    Frame {
      id: clock
      visible: Settings.clockWidget
      width: root.colW; height: Math.round((202 + (Settings.systemWidget ? 110 : 0) + (Settings.sunWidget ? 88 : 0)) * root.k)
      Text {
        x: 4; y: clock.head + 3
        text: Time.time; color: Theme.ink
        font.family: Theme.display; font.weight: Theme.figureWeight; font.pixelSize: 150 * root.k; font.letterSpacing: -1
      }
      Row {
        visible: Settings.systemWidget
        x: 4; y: clock.head + Math.round(200 * root.k)
        spacing: Math.round(28 * root.k)
        Repeater {
          model: [Theme.compute, Theme.store, Theme.store, Theme.compute]
          Column {
            required property color modelData
            spacing: 3
            Rectangle { width: 6; height: 1; color: modelData }
            Rectangle { width: 10; height: 6; color: Theme.inkMuted }
            Rectangle { width: Math.round(126 * root.k); height: 1; color: modelData }
          }
        }
      }
      Item {
        visible: Settings.sunWidget
        x: 4; width: parent.width - 8; height: 14
        y: parent.height - height - 4
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.inkMuted }
        Rectangle { x: parent.width * 0.62; y: 2; width: 4; height: 4; radius: 2; color: Theme.ink }
      }
    }
    Frame {
      id: media
      visible: Settings.mediaWidget
      width: root.colW; height: Math.round(205 * root.k)
      Rectangle { x: Math.round(16 * root.k); y: media.head + 3; width: Math.round(150 * root.k); height: Math.round(124 * root.k); color: "transparent"; border.width: 1; border.color: Theme.ink }
      Rectangle { x: Math.round(187 * root.k); y: media.head + 5; width: 24; height: 3; color: Theme.ink }
      Rectangle { x: Math.round(187 * root.k); y: media.height - 9; width: Math.round(285 * root.k); height: 2; color: Theme.link }
      Rectangle { x: Math.round(490 * root.k); y: 1; width: 1; height: parent.height - 2; color: Theme.inkMuted }
    }
  }
}
