import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../primitives"
import "../services"

// Background layer for one screen (design v3, desktop A: tile grid).
// Primary screen: today (time, date, one system line) and now playing on
// the left, the workspace numeral tile on the right. Other screens: the
// numeral tile only. Windows cover all of it, so tiles show only on an empty
// workspace.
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

  readonly property int margin: Theme.gapXl
  readonly property int left: Theme.barInset + margin    // past a left bar
  readonly property int gutter: Theme.gapL
  readonly property int topY: Theme.barTop + 40
  readonly property int colW: Math.min(640, Math.floor((width - left - margin - gutter) * 0.42))

  readonly property bool media: Settings.mediaWidget && Media.present

  // The grid, shown: a faint cross at every 96 px intersection, like a
  // drawing board. Plain rectangles: a full-screen Canvas held about 38 MB
  // of image memory on the software renderer.
  // In its own layer item: Repeater delegates join the parent last, which
  // would draw the crosses over the tiles.
  Item {
    anchors.fill: parent
    Repeater {
      model: Settings.value("desktop.grid") ? Math.ceil((root.width - root.left) / 96) * Math.ceil((root.height - root.topY) / 96) : 0
      Item {
        required property int index
        readonly property int cols: Math.ceil((root.width - root.left) / 96)
        x: root.left + (index % cols) * 96 - 4; y: root.topY + Math.floor(index / cols) * 96 - 4
        width: 10; height: 10
        Rectangle { y: 4; width: 10; height: 1; color: Theme.inkFaint }
        Rectangle { x: 4; width: 1; height: 10; color: Theme.inkFaint }
      }
    }
  }

  NumeralTile {
    visible: Settings.numeral
    index: String(root.primary ? 1 + Settings.clockWidget + root.media : 1).padStart(3, "0")
    ws: Compositor.workspaceOn(root.modelData) % 10 || Compositor.workspaceOn(root.modelData)   // 11-19 show as 1-9
    x: root.primary ? root.left + root.colW + root.gutter : root.left
    y: root.topY
    width: root.width - x - root.margin
    height: root.height - root.topY - root.margin
  }

  // Tiles exist on the primary screen only: Stats and Media are shared
  // singletons, and a hidden copy would switch their polling off.
  Loader {
    active: root.primary
    x: root.left; y: root.topY
    // Quiet: the tiles fade back slowly (4 s, like the idle dim) and return fast.
    opacity: Ui.quiet ? 0.12 : 1
    Behavior on opacity { Ease { duration: Ui.quiet ? Theme.durDim : Theme.durDefault } }
    sourceComponent: Column {
      spacing: root.gutter
      // Each tile exists only while shown, so a hidden tile holds no memory.
      Loader { active: Settings.clockWidget; sourceComponent: ClockTile { width: root.colW; system: Settings.systemWidget; sun: Settings.sunWidget && (root.height > 720 || !root.media); live: root.showing } }
      Loader { active: root.media; sourceComponent: MediaTile { width: root.colW; live: root.clear } }
    }
  }
}
