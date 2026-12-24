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
  readonly property var workspaces: src.item?.workspaces ?? [{ id: 1, active: true, urgent: false }]
  readonly property int activeWorkspace: src.item?.activeWorkspace ?? 1
  readonly property string activeTitle: src.item?.activeTitle ?? ""

  function focusWorkspace(id) { src.item?.focusWorkspace(id); }
  function cycleWorkspace(delta) { src.item?.cycleWorkspace(delta); }
  function dpms(on) { src.item?.dpms(on); }

  LazyLoader {
    id: src
    active: root.isHyprland
    source: "HyprlandSource.qml"
  }
}
