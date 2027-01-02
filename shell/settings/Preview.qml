import QtQuick
import Quickshell
import "../theme"
import "../services"
import "../bar"
import "../desktop"

// Scaled real bar and desktop widgets; clicks stay on the picture.
Rectangle {
  id: root
  readonly property real k: 0.14
  readonly property bool wall: Settings.wallpaperMode
  readonly property bool sideBar: Theme.barStyle.left
  width: Math.round(1920 * k); height: Math.round(1080 * k)
  color: Theme.paper
  clip: true

  Image { visible: root.wall; anchors.fill: parent; source: Settings.wallpaper; fillMode: Image.PreserveAspectCrop; asynchronous: true }

  // The bar at full size, scaled down.
  Item {
    id: barBox
    width: root.sideBar ? Theme.barWidth : 1920
    height: root.sideBar ? 1080 : 40
    transform: Scale { xScale: root.k; yScale: root.k }
    BarContent { anchors.fill: parent }
  }

  // The desktop widgets at full size, scaled down.
  Item {
    id: deskBox
    width: 1920; height: 420
    anchors.bottom: parent.bottom
    transform: Scale { xScale: root.k; yScale: root.k; origin.y: 420 }
    DesktopTiles {
      x: root.sideBar ? Theme.barWidth + Theme.gapL : Theme.gapL
      width: 1920 - x - Theme.gapL
      anchors.bottom: parent.bottom
      live: false; clear: false; floating: root.wall; windowHeight: 1080
    }
  }

  MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: (w) => w.accepted = true; onClicked: (m) => m.accepted = true }
}
