import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Background layer for one screen. Primary screen: a display along the bottom
// with the time and the system (ClockTile), and now playing above it. Other
// screens are empty. Windows cover it all.
PanelWindow {
  id: root
  required property var modelData
  screen: modelData
  readonly property bool primary: Screens.isPrimary(modelData)
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "datum-desktop"
  color: Theme.paper
  // Poll stats while the desktop can be seen: on an empty workspace, and
  // behind translucent (blurred) windows too, so only a fullscreen window or
  // the lock screen pauses them.
  readonly property bool showing: primary && !Ui.locked && !Compositor.coveredOn(modelData)

  // Motion (the record and the level bars) costs a redraw 12 times a second,
  // so it needs a clear view: a tiled window stops it.
  readonly property bool clear: showing && !Compositor.tiledOn(modelData)

  readonly property int margin: Theme.gapL
  readonly property int left: Theme.barInset + margin    // past a left bar
  readonly property real room: width - left - margin

  // No room for both on a small screen.
  readonly property bool media: Settings.mediaWidget && Media.present && (height > 760 || room >= 1080)

  // Tiles exist on the primary screen only: Stats and Media are shared
  // singletons, and a hidden copy would switch their polling off.
  Loader {
    id: tiles
    active: root.primary
    x: root.left; width: root.room
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.margin
    // Quiet: it fades back slowly (4 s, like the idle dim) and returns fast.
    opacity: Ui.quiet ? 0.12 : 1
    // Not in the gaps between tiled windows.
    readonly property bool shown: !Compositor.tiledOn(root.modelData)
    visible: shown
    Behavior on opacity { Ease { duration: Ui.quiet ? Theme.durDim : Theme.durDefault } }
    sourceComponent: Column {
      id: column
      // Tell the OSD how much room the display takes, while it can be seen.
      readonly property int band: tiles.shown ? clock.height + 2 * root.margin : 0
      onBandChanged: Ui.desktopBand = band
      Component.onCompleted: Ui.desktopBand = band
      Component.onDestruction: Ui.desktopBand = 0
      // Each part exists only while shown, so a hidden one holds no memory.
      // The land stands on the display, beside the song.
      Item {
        readonly property bool land: Settings.sunWidget && Settings.clockWidget && root.height > 760
        width: root.room; height: Math.max(player.active ? player.height + Theme.gapS : 0, sky.active ? sky.height : 0)
        Loader { id: player; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.gapS; active: root.media; visible: active; sourceComponent: MediaTile { width: Math.min(640, root.room); live: root.clear } }
        Loader {
          id: sky
          active: parent.land; visible: active
          anchors.right: parent.right; anchors.bottom: parent.bottom
          sourceComponent: Land { room: root.room - (player.active ? player.width + Theme.gapM : 0); song: root.media ? Media.title : "" }
        }
      }
      Loader {
        id: clock
        active: Settings.clockWidget || Settings.systemWidget; visible: active
        sourceComponent: ClockTile { width: Settings.systemWidget ? root.room : Math.min(root.room, 456); clock: Settings.clockWidget; system: Settings.systemWidget; sun: Settings.sunWidget; live: root.showing }
      }
    }
  }
}
