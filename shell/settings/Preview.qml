import QtQuick
import "../theme"
import "../services"

// Small live picture of the desktop: bar, now playing and the display along
// the bottom, as they are set on this page.
Rectangle {
  id: root
  readonly property real k: 0.14
  readonly property bool side: Theme.barSide === "left"
  readonly property real bar: Math.round((side ? 56 : 40) * k)
  readonly property real margin: 5
  width: Math.round(1920 * k); height: Math.round(1080 * k)
  color: Theme.paper
  clip: true
  // Wallpaper mode: the picture, and the tiles float at the bottom right.
  Image { visible: Settings.wallpaperMode; anchors.fill: parent; source: Settings.wallpaper; fillMode: Image.PreserveAspectCrop; asynchronous: true }
  readonly property bool wall: Settings.wallpaperMode
  readonly property bool pills: Theme.barPills
  readonly property bool ruler: Theme.barRuler

  Grid {
    x: root.side ? 2 : root.pills ? 0 : 6; y: root.side ? 6 : 2
    anchors.horizontalCenter: root.pills ? parent.horizontalCenter : undefined
    spacing: root.pills ? 3 : 4
    columns: root.side ? 1 : 9; spacing: 4
    Repeater { model: 9; Rectangle { required property int index; width: 3; height: 3; color: index === 0 ? Theme.ink : Theme.inkMuted } }
  }
  Rectangle { visible: !root.side; anchors.right: parent.right; anchors.rightMargin: root.pills ? 4 : 6; y: 3; width: 26; height: 3; color: Theme.ink }
  // The two pills of the pills bar, and the ruler band.
  Rectangle { visible: root.pills; anchors.horizontalCenter: parent.horizontalCenter; y: 0; width: 48; height: 12; radius: 6; color: Qt.alpha(Theme.paperRaised, 0.85) }
  Rectangle { visible: root.pills; anchors.right: parent.right; anchors.rightMargin: 2; y: 0; width: 34; height: 12; radius: 6; color: Qt.alpha(Theme.paperRaised, 0.85) }
  Rectangle { visible: root.ruler; anchors { left: parent.left; right: parent.right; top: parent.top } height: 4; color: Theme.paper }

  Column {
    x: (root.side ? root.bar : 0) + root.margin
    width: parent.width - x - root.margin
    anchors.right: root.wall ? parent.right : undefined
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.margin
    spacing: 2
    Rectangle {
      visible: Settings.mediaWidget
      width: parent.width * 0.42; height: 15; color: root.wall ? Qt.alpha(Theme.paperRaised, 0.86) : Theme.surface; radius: root.wall ? 3 : 0
      Rectangle { x: 4; y: 4; width: 36; height: 2; color: Theme.ink }
      Rectangle { x: 4; y: 9; width: 50; height: 2; color: Theme.link }
    }
    Rectangle {
      visible: Settings.clockWidget || Settings.systemWidget
      width: root.wall ? parent.width * 0.6 : parent.width; height: 46; color: root.wall ? Qt.alpha(Theme.paperRaised, 0.86) : Theme.surface; radius: root.wall ? 3 : 0
      Text {
        id: time
        visible: Settings.clockWidget
        x: 5; y: 2
        text: Time.time; color: Theme.ink
        font.family: Theme.dots; font.weight: Font.Black; font.pixelSize: 26
        renderType: Text.NativeRendering
      }
      Rectangle { visible: time.visible && Settings.sunWidget; x: 6; y: 37; width: time.width - 4; height: 2; color: Theme.ink }
      Row {
        visible: Settings.systemWidget
        x: time.visible ? time.width + 18 : 6; y: 8; spacing: 8
        readonly property real each: (parent.width - x - 6 - 3 * spacing) / 4
        Repeater {
          model: [Theme.compute, Theme.store, Theme.store, Theme.compute]
          Column {
            required property color modelData
            width: parent.each; spacing: 4
            Rectangle { width: 12; height: 2; color: modelData }
            Rectangle { width: 16; height: 8; color: Theme.ink }
            Rectangle { width: parent.width; height: 5; color: modelData }
          }
        }
      }
    }
  }
}
