import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Background layer for one screen: paper, the active workspace as a huge
// outlined numeral, and on the primary screen the widgets column. Windows
// cover all of it, so widgets show only on an empty workspace.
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

  // The numeral cross-fades on workspace switch: the old one fades out while
  // the new one fades in.
  readonly property int ws: Compositor.workspaceOn(modelData)
  property int shownA: ws
  property int shownB: ws
  property bool onA: true
  onWsChanged: { if (onA) shownB = ws; else shownA = ws; onA = !onA; }
  component Num: Numeral {
    size: root.height * 0.76
    x: root.width - width - root.width * 0.02
    y: root.height - height * 0.82
    Behavior on opacity { NumberAnimation { duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }
  }
  Item {
    anchors.fill: parent
    visible: Settings.numeral
    Num { number: root.shownA; opacity: root.onA ? 1 : 0 }
    Num { number: root.shownB; opacity: root.onA ? 0 : 1 }
  }

  // Widgets exist on the primary screen only: Stats and Media are shared
  // singletons, and a hidden copy would switch their polling off.
  Loader {
    active: root.primary
    x: 48; y: Theme.barHeight + 48
    sourceComponent: Column {
      spacing: 64
      ClockWidget { visible: Settings.clockWidget }
      SystemWidget { visible: Settings.systemWidget; live: root.showing && visible }
      MediaWidget { visible: Settings.mediaWidget; live: root.showing && visible }
    }
  }
}
