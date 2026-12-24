pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monitor layout through Hyprland. Changes apply at once with `hyprctl eval`
// and revert after 15 s unless kept (like Plasma), so a bad mode can never
// leave you without a screen. Kept layouts are written to
// ~/.local/state/datum/monitors.lua, which hypr/monitors.lua loads at start.
Singleton {
  id: root
  // [{ name, make, model, width, height, refresh, scale, x, y, disabled, modes: ["1920x1080@100.00Hz", ...] }]
  property var monitors: []
  property var saved: null            // layout before the pending change
  property int countdown: 0           // seconds left to keep or revert
  readonly property bool pendingConfirm: countdown > 0

  function refresh() { if (!query.running) query.running = true; }
  Process {
    id: query
    command: ["hyprctl", "-j", "monitors", "all"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.monitors = JSON.parse(text).map((m) => ({
            name: m.name, make: m.make, model: m.model, width: m.width, height: m.height,
            refresh: m.refreshRate, scale: m.scale, x: m.x, y: m.y, disabled: m.disabled,
            modes: m.availableModes }));
        } catch (e) {}
      }
    }
  }
  Connections { target: Compositor; function onMonitorsChanged() { root.refresh(); } function onConfigReloaded() { root.refresh(); } }
  Component.onCompleted: refresh()

  // One Hyprland monitor rule from our record.
  function rule(m) {
    if (m.disabled) return 'hl.monitor({ output = "' + m.name + '", disabled = true })';
    const mode = m.width + "x" + m.height + "@" + (Math.round(m.refresh * 100) / 100);
    return 'hl.monitor({ output = "' + m.name + '", mode = "' + mode + '", position = "' + m.x + "x" + m.y + '", scale = ' + m.scale + ' })';
  }
  function applyAll(list) {
    Quickshell.execDetached(["hyprctl", "eval", list.map(rule).join("; ")]);
    refreshSoon.restart();
  }
  Timer { id: refreshSoon; interval: 400; onTriggered: root.refresh() }

  // Change one monitor: fields like { width, height, refresh } or { scale } or { disabled }.
  function change(name, fields) {
    const next = monitors.map((m) => m.name === name ? Object.assign({}, m, fields) : m);
    if (next.every((m) => m.disabled)) return false;       // never turn off the last screen
    // Keep the layout side by side: the laptop panel stays left of the others.
    arrange(next);
    if (!pendingConfirm) saved = monitors.map((m) => Object.assign({}, m));
    applyAll(next);
    countdown = 15;
    return true;
  }
  // Side by side, top aligned: external screens from x = 0 to the right in
  // list order, the laptop panel (eDP) to the left of them, as in Plasma here.
  function arrange(list) {
    const on = list.filter((m) => !m.disabled);
    const ext = on.filter((m) => !m.name.startsWith("eDP"));
    const lap = on.filter((m) => m.name.startsWith("eDP"));
    let x = 0;
    for (const m of ext) { m.x = x; m.y = 0; x += Math.round(m.width / m.scale); }
    let left = 0;
    for (const m of lap) { left -= Math.round(m.width / m.scale); m.x = ext.length ? left : 0; m.y = 0; }
  }
  function keep() {
    countdown = 0; saved = null;
    const lines = ["-- Written by the DATUM display panel. Delete this file to go back to hypr/monitors.lua."]
      .concat(monitors.map(rule));
    const path = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/monitors.lua";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1"', "sh", path, lines.join("\n")]);
  }
  function revert() {
    countdown = 0;
    if (saved) applyAll(saved);
    saved = null;
  }
  Timer {
    interval: 1000; repeat: true; running: root.countdown > 0
    onTriggered: { root.countdown--; if (root.countdown === 0) root.revert(); }
  }
}
