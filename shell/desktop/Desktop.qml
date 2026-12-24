import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Background layer for one screen (design v3, desktop A: tile grid).
// Primary screen: time and now playing on the left, system on the right of
// it, the month strip under both, and the workspace numeral tile on the
// right. Other screens: the numeral tile only. Windows cover all of it, so
// tiles show only on an empty workspace.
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
  // Poll stats and audio levels only while the desktop can be seen.
  readonly property bool showing: primary && Compositor.emptyOn(modelData)

  readonly property int margin: Theme.gapXl
  readonly property int gutter: Theme.gapL
  readonly property int topY: Theme.barHeight + 40
  readonly property int colW: Math.min(560, Math.floor((width - margin * 2 - gutter * 2) / 3.1))

  NumeralTile {
    visible: Settings.numeral
    ws: Compositor.workspaceOn(root.modelData)
    x: root.primary ? root.margin + root.colW * 2 + root.gutter * 2 : root.margin
    y: root.topY
    width: root.width - x - root.margin
    height: root.height - root.topY - root.margin
  }

  // Tiles exist on the primary screen only: Stats and Media are shared
  // singletons, and a hidden copy would switch their polling off.
  Loader {
    active: root.primary
    x: root.margin; y: root.topY
    sourceComponent: Column {
      spacing: root.gutter
      Row {
        spacing: root.gutter
        Column {
          id: leftCol
          spacing: root.gutter
          ClockTile { width: root.colW; height: Math.max(implicitHeight, media.visible ? 0 : stats.implicitHeight); visible: Settings.clockWidget }
          MediaTile { id: media; width: root.colW; visible: Settings.mediaWidget && Media.present; live: root.showing && Settings.mediaWidget }
        }
        // Same height as the left column, so the row ends on one line.
        StatsTile { id: stats; width: root.colW; height: Math.max(implicitHeight, leftCol.height); visible: Settings.systemWidget; live: root.showing && visible }
      }
      MonthTile { width: root.colW * 2 + root.gutter; visible: Settings.clockWidget }
    }
  }
}
