pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "display-geometry.js" as Geo

// Monitor layout through Hyprland. Changes apply at once with `hyprctl eval`
// and revert after 15 s unless kept (like Plasma), so a bad mode can never
// leave you without a screen. A change that only moves screens or turns some
// off is safe, because the others already work, so it is kept at once. Kept layouts are written to
// ~/.local/state/datum/monitors.lua, which hypr/monitors.lua loads at start.
Singleton {
  id: root
  // [{ name, make, model, inches, width, height, refresh, scale, x, y,
  //    transform, vrr, vrrRule, vrrCapable, mirror, disabled,
  //    modes: ["1920x1080@100.00Hz", ...] }]
  readonly property var geo: Geo
  property var monitors: []
  property var saved: null            // layout before the pending change
  property var applied: null          // layout that waits for Keep
  property int countdown: 0           // seconds left to keep or revert
  readonly property bool pendingConfirm: countdown > 0

  function refresh() { if (query.running) again = true; else query.running = true; }
  property bool again: false
  Process {
    id: query
    command: ["hyprctl", "-j", "monitors", "all"]
    onExited: if (root.again) { root.again = false; Qt.callLater(root.refresh); }
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          // FALLBACK is Hyprland's stand-in when no screen is on.
          const all = JSON.parse(text).filter((m) => m.name !== "FALLBACK");
          // mirrorOf is a monitor id here, a name in some versions.
          const mirror = (v) => !v || v === "none" ? "" : all.find((m) => String(m.id) === String(v))?.name ?? String(v);
          root.monitors = all.map((m) => {
            // A screen that was off since the start can report no mode.
            const first = Geo.parseMode((m.availableModes ?? [])[0]) ?? { w: 1920, h: 1080, r: 60 };
            const live = m.width > 0 && m.height > 0;
            return {
              name: m.name, make: m.make, model: m.model,
              inches: Math.round(Math.hypot(m.physicalWidth ?? 0, m.physicalHeight ?? 0) / 25.4),
              width: live ? m.width : first.w, height: live ? m.height : first.h,
              refresh: live && m.refreshRate > 0 ? m.refreshRate : first.r,
              scale: m.scale > 0 ? m.scale : 1, x: m.x, y: m.y, disabled: m.disabled,
              transform: m.transform ?? 0, vrr: m.vrr, vrrRule: root.keptVrr(m.name),
              vrrCapable: m.hardwareDetails?.vrrCapable ?? false,
              mirror: mirror(m.mirrorOf), modes: m.availableModes ?? [] };
          });
        } catch (e) { console.warn("datum: monitors:", e); }
      }
    }
  }
  Connections { target: Compositor; function onMonitorsChanged() { root.refresh(); } function onConfigReloaded() { root.refresh(); } }
  Component.onCompleted: refresh()

  function applyAll(list) {
    // Screens that stay on go first, so there is always one to show windows.
    const order = list.filter((m) => !m.disabled).concat(list.filter((m) => m.disabled));
    Quickshell.execDetached(["hyprctl", "eval", order.map(Geo.rule).join("; ")]);
    refreshSoon.restart(); verify.restart();
  }
  Timer { id: refreshSoon; interval: 400; onTriggered: root.refresh() }
  // A screen can take a second to wake. If it did not, say so.
  Timer { id: verify; interval: 2500; onTriggered: root.refresh() }
  readonly property string problem: {
    if (!pendingConfirm || !applied || countdown > 12) return "";
    const bad = applied.find((a) => !a.disabled && (monitors.find((m) => m.name === a.name)?.disabled ?? false));
    return bad ? bad.name + " did not turn on" : "";
  }

  // The kept file: one rule per line. Rules for screens that are not plugged
  // in now stay in it.
  readonly property string keptPath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/monitors.lua"
  FileView { id: keptFile; path: root.keptPath; blockLoading: true; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: root.keptText = text() }
  property string keptText: ""
  readonly property var keptLines: keptText.split("\n").map((l) => ({ name: l.match(/^hl\.monitor\(\{ output = "([^"]+)"/)?.[1] ?? "", line: l })).filter((l) => l.name)
  function keptVrr(name) { const v = keptLines.find((l) => l.name === name)?.line.match(/vrr = (\d)/)?.[1]; return v === undefined ? undefined : Number(v); }

  // Two kept places can overlap: a layout saved while a screen was unplugged
  // says nothing about that screen's old place. The pointer then cannot cross.
  // Put the later screen right of the others; the laptop panel moves first.
  // Only the shell does this (shell.qml), not the Settings app as well.
  property bool tidy: false
  onMonitorsChanged: if (tidy) tidySoon.restart()
  onTidyChanged: if (tidy) tidySoon.restart()
  Timer { id: tidySoon; interval: 1500; onTriggered: root.untangle() }
  property string untangled: ""       // tried already: never fight Hyprland
  function untangle() {
    if (pendingConfirm) return;
    const next = monitors.map((m) => Object.assign({}, m)), lap = (m) => /^eDP/.test(m.name) ? 1 : 0, done = [];
    let moved = "";
    for (const m of next.filter(Geo.isOn).sort((a, b) => lap(a) - lap(b))) {
      if (done.some((d) => Geo.covers(Geo.rect(m), Geo.rect(d)))) {
        m.x = Math.max(...done.map((d) => Geo.rect(d).x + Geo.rect(d).w)); m.y = done[0].y; moved = m.name;
      }
      done.push(m);
    }
    const key = JSON.stringify(monitors.map((m) => [m.name, m.x, m.y, m.scale, m.width]));
    if (!moved || key === untangled) return;
    untangled = key;
    apply(Geo.repair(next, done[0].name, moved), "Layout");
  }

  // ---- apply, keep, revert ----
  property string lastChange: ""
  // Change one screen at once (display panel).
  function change(name, fields, anchor) {
    const next = Geo.edited(monitors, name, fields, anchor);
    return next ? apply(next, name + " changed") : false;
  }
  // Apply a whole layout (Settings saves several changes at once).
  function apply(next, what) {
    if (!next.some(Geo.isOn)) return false;                      // never lose the last screen
    const now = !pendingConfirm && Geo.safe(next, monitors);
    if (!pendingConfirm) saved = monitors.map((m) => Object.assign({}, m));
    // A field left out keeps its value, so going back must name vrr as well.
    for (const m of saved) if (m.vrrRule === undefined && next.find((n) => n.name === m.name)?.vrrRule !== undefined) m.vrrRule = m.vrr ? 1 : 0;
    applied = next;
    lastChange = what;
    applyAll(next);
    if (now) keep(); else countdown = 15;
    return true;
  }
  function keep() {
    const list = applied ?? monitors;
    countdown = 0; saved = null; applied = null;
    const lines = ["-- Written by DATUM (display panel or Settings). Delete this file to go back to hypr/monitors.lua."]
      .concat(list.map(Geo.rule), keptLines.filter((l) => !list.some((m) => m.name === l.name)).map((l) => l.line));
    keptText = lines.join("\n");
    // Write beside it and rename: a reload never reads half a file.
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1.tmp" && mv "$1.tmp" "$1"', "sh", keptPath, keptText]);
  }
  function revert() {
    countdown = 0; applied = null;
    if (saved) applyAll(saved);
    saved = null;
  }
  Timer {
    interval: 1000; repeat: true; running: root.countdown > 0
    onTriggered: { root.countdown--; if (root.countdown === 0) root.revert(); }
  }
}
