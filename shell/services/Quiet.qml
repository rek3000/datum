pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Focus mode: the bar keeps the mark, workspace number and time; nothing sleeps.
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
