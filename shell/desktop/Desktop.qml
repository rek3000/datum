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
  // Poll stats and audio levels while the desktop can be seen: on an empty
  // workspace, and behind translucent (blurred) windows too, so only a
  // fullscreen window pauses them.
  readonly property bool showing: primary && !Compositor.coveredOn(modelData)

  readonly property int margin: Theme.gapXl
  readonly property int left: Theme.barInset + margin    // past a left bar
  readonly property int gutter: Theme.gapL
  readonly property int topY: Theme.barTop + 40
  readonly property int colW: Math.min(640, Math.floor((width - left - margin - gutter) * 0.42))

  // The grid, shown: a faint cross at every 96 px intersection, like a
  // drawing board. Static, painted once per size or mode change.
  Canvas {
    anchors.fill: parent
    visible: Settings.value("desktop.grid")
    property color tone: Theme.inkFaint
    onToneChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
      const c = getContext("2d");
      c.reset();
      c.strokeStyle = tone; c.lineWidth = 1;
      c.beginPath();
      for (let x = root.left; x < width; x += 96)
        for (let y = root.topY; y < height; y += 96) {
          c.moveTo(x - 4.5, y + 0.5); c.lineTo(x + 5.5, y + 0.5);
          c.moveTo(x + 0.5, y - 4.5); c.lineTo(x + 0.5, y + 5.5);
        }
      c.stroke();
    }
  }

  NumeralTile {
    visible: Settings.numeral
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
      ClockTile { width: root.colW; visible: Settings.clockWidget; system: Settings.systemWidget; sun: Settings.sunWidget; live: root.showing && visible }
      MediaTile { width: root.colW; visible: Settings.mediaWidget && Media.present; live: root.showing && Settings.mediaWidget }
    }
  }
}
