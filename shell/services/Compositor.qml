pragma Singleton
import QtQuick
import Quickshell

// Compositor facade. In Hyprland it loads HyprlandSource.qml. In any other
// session (Plasma, for previews) it reports one active workspace and no title,
// so the shell never touches Hyprland IPC outside Hyprland.
Singleton {
  id: root
  readonly property bool isHyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

  // [{ id: int, active: bool, urgent: bool }], sorted, occupied plus active only
  readonly property var workspaces: src.item?.workspaces ?? [{ id: 1, label: 1, active: true, urgent: false }]
  readonly property int activeWorkspace: src.item?.activeWorkspace ?? 1
  readonly property string activeTitle: src.item?.activeTitle ?? ""
  readonly property var privatePids: src.item?.privatePids ?? []
  readonly property bool fullscreenFocused: src.item?.fullscreenFocused ?? false
  readonly property bool screencasting: src.item?.screencasting ?? false
  readonly property bool mirrored: src.item?.mirrored ?? false

  function focusWorkspace(id) { src.item?.focusWorkspace(id); }
  function cycleWorkspace(delta) { src.item?.cycleWorkspace(delta); }
  function dpms(on) { src.item?.dpms(on); }
  function focusApp(names) { return src.item?.focusApp(names) ?? false; }
  // Active workspace shown on a given screen (1 outside Hyprland).
  function workspaceOn(screen) { return src.item?.workspaceOn(screen) ?? 1; }
  // This screen's own workspaces, [{ id, label, active, urgent, windows }].
  function workspacesOn(screen) { return src.item?.workspacesOn(screen) ?? [{ id: 1, label: 1, active: true, urgent: false }]; }
  function focusNext(windows) { src.item?.focusNext(windows); }
  function sendWindows(windows, id) { src.item?.sendWindows(windows, id); }
  // 1 to 9 workspaces for each screen; the user adds and removes them.
  function countOn(screen) { return src.item?.countOn(screen) ?? 1; }
  function addWorkspace(screen) { src.item?.addWorkspace(screen); }
  function removeWorkspace(screen, id) { src.item?.removeWorkspace(screen, id); }
  // The app of a Hyprland window, { name, icon }.
  function appOf(t) { return src.item?.appOf(t) ?? { name: "", icon: "" }; }
  // The apps on a workspace, [{ name, icon, windows: [address] }].
  function appsOn(id) { return src.item?.appsOn(id) ?? []; }
  // True when the active workspace on a screen has no windows (desktop visible).
  function emptyOn(screen) { return src.item?.emptyOn(screen) ?? true; }
  // True when a tiled window covers the desktop on a screen.
  function tiledOn(screen) { return src.item?.tiledOn(screen) ?? false; }
  // True when a fullscreen window hides the desktop on a screen.
  function coveredOn(screen) { return src.item?.coveredOn(screen) ?? false; }

  signal configReloaded()
  signal monitorsChanged()
  Connections {
    target: src.item
    function onConfigReloaded() { root.configReloaded(); }
    function onMonitorsChanged() { root.monitorsChanged(); }
  }

  LazyLoader {
    id: src
    active: root.isHyprland
    source: "HyprlandSource.qml"
  }
}
