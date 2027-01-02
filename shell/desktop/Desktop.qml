import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../primitives"
import "../services"

// Background layer for one screen; widgets on the primary screen only.
PanelWindow {
  id: root
  required property var modelData
  screen: modelData
  readonly property bool primary: Screens.isPrimary(modelData)
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "datum-desktop"
  color: Settings.wallpaperMode ? "transparent" : Theme.paper
  // Wallpaper mode: the picture fills the screen; the scrim keeps the bar and widgets readable.
  Image {
    visible: Settings.wallpaperMode
    anchors.fill: parent
    source: Settings.wallpaperMode ? Settings.wallpaper : ""
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize: Qt.size(root.width, root.height)
  }
  Rectangle {
    visible: Settings.wallpaperMode && Settings.scrim
    anchors { left: parent.left; right: parent.right; top: parent.top }
    height: Math.max(Theme.barHeight + Theme.gapL, 96)
    gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.scrim, 0.45) } GradientStop { position: 1; color: Qt.alpha(Theme.scrim, 0) } }
  }
  Rectangle {
    visible: Settings.wallpaperMode && Settings.scrim
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: Math.max(280, root.height * 0.3)
    gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.scrim, 0) } GradientStop { position: 1; color: Qt.alpha(Theme.scrim, 0.5) } }
  }
  // Poll stats while the desktop can be seen; a fullscreen window or the lock stops it.
  readonly property bool showing: primary && !Ui.locked && !Compositor.coveredOn(modelData)

  // The level bars redraw 12 times a second; a tiled window stops them.
  readonly property bool clear: showing && !Compositor.tiledOn(modelData)

  readonly property int margin: Theme.gapL
  // Height of the widget band: the OSD sits above it (through Layout).
  readonly property int band: tiles.shown && tiles.item ? Math.round(tiles.item.clockHeight + 2 * margin) : 0
  readonly property int left: Theme.barInset + margin    // past a left bar
  readonly property real room: width - left - margin

  // Tiles on the primary screen only: Stats and Media are shared singletons.
  readonly property bool wall: Settings.wallpaperMode
  Loader {
    id: tiles
    active: root.primary
    x: root.left; width: root.room
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.margin
    // Quiet: fades slowly, returns fast.
    opacity: Quiet.quiet ? 0.12 : 1

    readonly property bool shown: !Compositor.tiledOn(root.modelData)
    visible: shown
    Behavior on opacity { Ease { duration: Quiet.quiet ? Theme.durDim : Theme.durDefault } }
    sourceComponent: DesktopTiles {
      windowHeight: root.height
      live: root.showing; clear: root.clear; floating: root.wall
    }
  }
  Component.onCompleted: if (root.primary) Layout.desktop = root
  Component.onDestruction: if (Layout.desktop === root) Layout.desktop = null

  // The station plate, top left past the bar: the place, its coordinates and
  // where the sun is, in micro-caps. A tiled window covers it.
  Loader {
    active: root.primary
    x: root.left; y: Theme.barTop + Theme.gapM
    visible: !Compositor.tiledOn(root.modelData)
    opacity: Quiet.quiet ? 0.12 : 1
    Behavior on opacity { Ease { duration: Quiet.quiet ? Theme.durDim : Theme.durDefault } }
    sourceComponent: StationPlate { floating: root.wall }
  }
}
