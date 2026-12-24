import QtQuick
import Quickshell
import Quickshell.Hyprland

// Loaded only inside Hyprland. See Compositor.qml.
Scope {
  readonly property int activeWorkspace: Hyprland.focusedWorkspace?.id ?? 1
  readonly property string activeTitle: Hyprland.activeToplevel?.title ?? ""
  readonly property var workspaces: {
    const list = Hyprland.workspaces.values
      .filter((w) => w.id > 0)
      .map((w) => ({ id: w.id, active: w.id === activeWorkspace, urgent: w.urgent ?? false }));
    if (!list.some((w) => w.active)) list.push({ id: activeWorkspace, active: true, urgent: false });
    return list.sort((a, b) => a.id - b.id);
  }

  function focusWorkspace(id) { Hyprland.dispatch("workspace " + id); }
  function cycleWorkspace(delta) { Hyprland.dispatch("workspace " + (delta > 0 ? "e+1" : "e-1")); }
}
