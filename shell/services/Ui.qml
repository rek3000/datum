pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Shared UI state between surfaces (bar opens the session menu, etc.).
Singleton {
  id: root
  property bool sessionOpen: false
  property bool tourOpen: false       // first-run tour (tour/Tour.qml)
  // Ask the primary bar to open a panel: "network" | "audio" | "calendar" | "brightness" | "display" | "battery".
  signal openPanel(string name)

  // ---- quiet ----
  // The screen goes quiet after a minute without input, or while focus mode
  // is on: the bar keeps the mark, the workspace number (the one red) and the
  // time, and the desktop tiles fade back. Nothing sleeps; this is visual only.
  // Focus mode also holds notifications, like do not disturb.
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
