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
  readonly property bool primary: modelData.name === "HDMI-A-1" || Quickshell.screens.length === 1
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "datum-desktop"
  color: Theme.paper
  // Poll stats and audio levels only while the desktop can be seen.
  readonly property bool showing: primary && Compositor.emptyOn(modelData)

  Numeral {
    number: Compositor.workspaceOn(root.modelData)
    size: root.height * 0.76
    x: root.width - width - root.width * 0.02
    y: root.height - height * 0.82
  }

  // Widgets exist on the primary screen only: Stats and Media are shared
  // singletons, and a hidden copy would switch their polling off.
  Loader {
    active: root.primary
    x: 48; y: Theme.barHeight + 48
    sourceComponent: Column {
      spacing: 64
      ClockWidget {}
      SystemWidget { live: root.showing }
      MediaWidget { live: root.showing }
    }
  }
}
