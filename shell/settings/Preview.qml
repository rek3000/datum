import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Appearance preview: the desktop drawn small (1/5 of a 1920 x 1080
// screen), following the settings as they change: mode (the whole window
// follows it), typeface, bar side, grid, workspace numeral and tiles.
// A schematic, not a capture: tiles are boxes with their real layout.
Rectangle {
  id: root
  readonly property real k: 0.2
  readonly property bool side: Theme.barSide === "left"
  readonly property real barH: side ? 0 : Math.round(40 * k)
  readonly property real barW: side ? Math.round(56 * k) : 0
  readonly property real margin: Math.round(48 * k)
  readonly property real gutter: Math.round(24 * k)
  readonly property real x0: barW + margin
  readonly property real y0: barH + Math.round(40 * k)
  readonly property real colW: Math.round(Math.min(640, (1920 - (56 * side + 48) - 48 - 24) * 0.42) * k)
  width: 1920 * k; height: 1080 * k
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

  // Workspace numeral, right of the tiles.
  Item {
    visible: Settings.numeral
    x: root.x0 + root.colW + root.gutter; y: root.y0
    width: root.width - x - root.margin; height: root.height - y - root.margin
    Rectangle { anchors.fill: parent; color: "transparent"; border.width: Theme.hairline; border.color: Theme.inkFaint }
    Text {
      anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.rightMargin: 4; anchors.bottomMargin: -14
      text: "1"; color: Theme.ink; font.family: Theme.display; font.weight: Font.Bold; font.pixelSize: 120
    }
  }

  // Tiles: clock (with system and sun), then now playing.
  Column {
    x: root.x0; y: root.y0; spacing: root.gutter
    Rectangle {
      visible: Settings.clockWidget
      width: root.colW; height: clockCol.height + 12
      color: Theme.paper; border.width: Theme.hairline; border.color: Theme.ink
      Column {
        id: clockCol
        x: 6; y: 6; width: parent.width - 12; spacing: 4
        Text {
          text: Time.time; color: Theme.ink
          font.family: Theme.display; font.weight: Theme.figureWeight; font.pixelSize: 30; font.letterSpacing: -1
        }
        Row {
          visible: Settings.systemWidget
          spacing: 8
          Repeater {
            model: [Theme.compute, Theme.store, Theme.store, Theme.ink]
            Column {
              required property color modelData
              spacing: 2
              Rectangle { width: 18; height: 2; color: modelData }
              Rectangle { width: 18; height: 6; color: Theme.inkFaint }
            }
          }
        }
        Item {
          visible: Settings.sunWidget
          width: parent.width; height: 14
          Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.ink }
          Rectangle { x: parent.width * 0.45; y: 2; width: 5; height: 5; radius: 3; color: Theme.ink }
        }
      }
    }
    Rectangle {
      visible: Settings.mediaWidget
      width: root.colW; height: 34
      color: Theme.paper; border.width: Theme.hairline; border.color: Theme.ink
      Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11; color: "transparent"; border.width: 1; border.color: Theme.ink }
      Rectangle { x: 34; y: 10; width: 50; height: 3; color: Theme.ink }
      Rectangle { x: 34; y: 18; width: 32; height: 3; color: Theme.inkFaint }
    }
  }
}
