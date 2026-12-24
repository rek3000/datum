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

  // Hyprland 0.55+ takes Lua dispatchers; it wraps the string as hl.dispatch(<string>).
  function focusWorkspace(id) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + Number(id) + " })"); }
  function workspaceOn(screen) { return Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? activeWorkspace; }
  function emptyOn(screen) {
    const w = Hyprland.monitorFor(screen)?.activeWorkspace;
    return !w || w.toplevels.values.length === 0;
  }
  function dpms(on) { Hyprland.dispatch('hl.dsp.dpms("' + (on ? "on" : "off") + '")'); }
  function cycleWorkspace(delta) { Hyprland.dispatch('hl.dsp.focus({ workspace = "' + (delta > 0 ? "e+1" : "e-1") + '" })'); }
}
