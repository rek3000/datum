pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The keys of a DATUM bind, for tips: the user's own keys when Settings >
// Shortcuts changed them (binds.json, see hypr/keys.lua), else the default.
Singleton {
  id: root
  property var changed: ({})
  FileView {
    id: file
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/binds.json"
    printErrors: false
    onLoaded: { try { root.changed = JSON.parse(text()); } catch (e) { root.changed = {}; } }
  }
  // Settings reloads Hyprland after each change.
  Connections { target: Compositor; function onConfigReloaded() { file.reload(); } }
  // desc: the bind's description in hypr/binds.lua. ["SUPER", "Esc"], or [] when the bind is off.
  function keys(desc, combo) {
    const c = changed[desc] ?? combo;
    return c ? c.split(" + ").map((k) => k === "Escape" ? "Esc" : k) : [];
  }
}
