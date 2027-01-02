import QtQuick
import Quickshell
import "../theme"
import "../services"
import "../bar"
import "../desktop"

// Small live picture of the desktop: the real bar and the real desktop
// widgets, scaled. Nothing is redrawn by hand, so the preview cannot drift
// from the surfaces it describes. Clicks stay here (an overlay eats them) so
// the bar in the picture does not open panels inside the Settings window.
Rectangle {
  id: root
  readonly property real k: 0.14
  readonly property bool wall: Settings.wallpaperMode
  readonly property bool sideBar: Theme.barStyle.left
  width: Math.round(1920 * k); height: Math.round(1080 * k)
  color: Theme.paper
  clip: true

  Image { visible: root.wall; anchors.fill: parent; source: Settings.wallpaper; fillMode: Image.PreserveAspectCrop; asynchronous: true }

  // The bar at full size, scaled down. Its own side and shape decide the rest.
  Item {
    id: barBox
    width: root.sideBar ? Theme.barWidth : 1920
    height: root.sideBar ? 1080 : 40
    transform: Scale { xScale: root.k; yScale: root.k }
    BarContent { anchors.fill: parent }
  }

  // The desktop widgets at full size, at the bottom, scaled down.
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

  // Clicks and wheel stay on the picture, not on the real controls inside it.
  MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: (w) => w.accepted = true; onClicked: (m) => m.accepted = true }
}
