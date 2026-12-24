import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../services"
import "."

// Launcher window on the focused monitor. Toggle with
// `qs -c datum ipc call launcher toggle` (Super+R, Super+Space).
Scope {
  id: root
  property bool open: false
  property string initial: ""              // text to prefill on the next open

  function toggle() { open = !open; }
  // Start loading desktop entries at shell start, so the first open is instant.
  Component.onCompleted: Search.apps

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.toggle(); }
    function open(): void { root.open = true; }
    function close(): void { root.open = false; }
    // Open with text already typed, e.g. "/" for files or ":" for settings.
    function query(text: string): void { root.initial = text; root.open = false; root.open = true; }
  }

  LazyLoader {
    active: root.open
    PanelWindow {
      id: win
      // Focused monitor in Hyprland, first screen elsewhere.
      screen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-launcher"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: "transparent"

      // Click outside the box closes.
      MouseArea { anchors.fill: parent; onClicked: root.open = false }

      LauncherPanel {
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.22)
        onClose: root.open = false
        Component.onCompleted: { reset(); Search.requestFiles(""); text = root.initial; root.initial = ""; openAnim.start(); }
        MouseArea { anchors.fill: parent; z: -1 }   // swallow clicks inside
        // Open: fade plus 8 px rise. Typing works at once; motion is cosmetic.
        opacity: 0
        transform: Translate { id: rise; y: Theme.slideOpen }
        ParallelAnimation {
          id: openAnim
          NumberAnimation { target: panel; property: "opacity"; to: 1; duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized }
          NumberAnimation { target: rise; property: "y"; to: 0; duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized }
        }
      }
    }
  }
}
