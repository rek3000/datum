pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Quiet state: after a minute idle, or in focus mode, the bar keeps only the
// mark, the workspace number and the time, and the desktop tiles fade.
// Visual only; nothing sleeps. Owned here, apart from the surface flags in Ui.
Singleton {
  id: root
  property bool focusMode: false
  readonly property bool idle: idleMon.isIdle
  readonly property bool quiet: focusMode || idle
  IdleMonitor { id: idleMon; enabled: Compositor.isHyprland; timeout: 60; respectInhibitors: true }

  // `qs -c datum ipc call ui focus on|off|toggle`, `ui status`
  IpcHandler {
    target: "ui"
    function focus(state: string): void { root.focusMode = state === "toggle" ? !root.focusMode : state === "on"; }
    function status(): string { return JSON.stringify({ focus: root.focusMode, idle: root.idle, quiet: root.quiet }); }
  }
}
