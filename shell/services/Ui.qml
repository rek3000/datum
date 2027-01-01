pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Shared UI state between surfaces (bar opens the session menu, etc.).
Singleton {
  id: root
  property bool sessionOpen: false
  property bool locked: false         // set by lock/Lock.qml; the desktop pauses behind it
  property bool tourOpen: false       // first-run tour (tour/Tour.qml)
  // Room the desktop display takes at the bottom of the primary screen, in
  // pixels from its bottom edge. 0 when nothing shows there. The OSD sits
  // above it, so a volume change never covers the time.
  property int desktopBand: 0
  // Ask the primary bar to open a panel: "network" | "audio" | "calendar" | "brightness" | "display" | "battery".
  signal openPanel(string name)

  // ---- quiet ----
  // After a minute idle, or in focus mode, the bar keeps only the mark,
  // workspace and time, and the tiles fade. Visual only; nothing sleeps.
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
