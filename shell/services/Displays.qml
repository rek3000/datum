pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
  property var monitors: []
  property var saved: null            // layout before the pending change
  property var applied: null          // layout that waits for KEEP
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
            const first = root.parseMode((m.availableModes ?? [])[0]) ?? { w: 1920, h: 1080, r: 60 };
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

  // ---- rules ----
  // Hyprland merges a new rule into the last one for that output: a field that
  // is left out keeps its old value. So write every field, or a screen that
  // was off, rotated or mirrored stays that way.
  function rule(m) {
    const out = "hl.monitor({ output = " + JSON.stringify(m.name);
    if (m.disabled) return out + ", disabled = true })";
    return out + ", disabled = false"
      + ', mode = "' + m.width + "x" + m.height + "@" + (Math.round(m.refresh * 1000) / 1000) + '"'
      + ', position = "' + Math.round(m.x) + "x" + Math.round(m.y) + '", scale = ' + (Math.round(m.scale * 1e6) / 1e6)
      + ", transform = " + (m.transform ?? 0) + ", mirror = " + JSON.stringify(m.mirror || "")
      // Only when chosen here: without it the misc.vrr option decides.
      + (m.vrrRule === undefined ? "" : ", vrr = " + m.vrrRule) + " })";
  }
  function applyAll(list) {
    // Screens that stay on go first, so there is always one to show windows.
    const order = list.filter((m) => !m.disabled).concat(list.filter((m) => m.disabled));
    Quickshell.execDetached(["hyprctl", "eval", order.map(rule).join("; ")]);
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

  // ---- modes and scales ----
  function parseMode(s) { const p = String(s ?? "").match(/^(\d+)x(\d+)@([\d.]+)/); return p ? { w: +p[1], h: +p[2], r: +p[3] } : null; }
  // Every mode once, largest and fastest first.
  function modes(m) {
    const seen = {}, out = [];
    for (const s of m?.modes ?? []) {
      const p = parseMode(s), key = p ? p.w + "x" + p.h + "@" + p.r : "";
      if (!p || seen[key]) continue;
      seen[key] = true; out.push(p);
    }
    // A custom mode, or a screen that lists none: the lists still show what is on.
    if (m && !out.some((p) => p.w === m.width && p.h === m.height)) out.push({ w: m.width, h: m.height, r: m.refresh });
    return out.sort((a, b) => (b.w * b.h - a.w * a.h) || (b.w - a.w) || (b.r - a.r));
  }
  function resolutions(m) {
    const out = [];
    for (const p of modes(m)) if (!out.some((o) => o.w === p.w && o.h === p.h)) out.push({ w: p.w, h: p.h });
    return out;
  }
  function rates(m, w, h) { return modes(m).filter((p) => p.w === w && p.h === h).map((p) => p.r); }
  // The rate nearest to `r`: 60.056 is the 60.06 mode, not the 59.94 one.
  function nearest(list, r) { return list.reduce((best, v) => best === undefined || Math.abs(v - r) < Math.abs(best - r) ? v : best, undefined); }
  function modeIndex(m) {
    const all = modes(m), r = nearest(rates(m, m.width, m.height), m.refresh);
    return all.findIndex((p) => p.w === m.width && p.h === m.height && p.r === r);
  }
  function rateText(r) { return (Math.abs(r - Math.round(r)) < 0.005 ? Math.round(r) : r.toFixed(2)) + " Hz"; }
  // Hyprland takes scales in steps of 1/120 that give whole logical pixels.
  // It changes any other scale by itself, so only offer these.
  function scales(m) {
    const out = [];
    for (let n = 90; n <= 360; n++)
      if ((m.width * 120) % n === 0 && (m.height * 120) % n === 0 && Math.min(m.width, m.height) * 120 / n >= 480) out.push(n / 120);
    return out.length ? out : [1];
  }
  function sameScale(a, b) { return Math.abs(a - b) < 0.005; }

  // ---- geometry, in logical pixels ----
  function isOn(m) { return !!m && !m.disabled && !m.mirror; }     // has its own place
  // Rotation by 90 or 270 degrees swaps width and height.
  function logical(m) {
    const odd = (m.transform ?? 0) % 2 === 1;
    return { w: Math.round((odd ? m.height : m.width) / m.scale), h: Math.round((odd ? m.width : m.height) / m.scale) };
  }
  function rect(m, at) { const l = logical(m); return { x: at?.x ?? m.x, y: at?.y ?? m.y, w: l.w, h: l.h }; }
  // Shared length on each axis; negative is a gap.
  function overlap(a, b) { return { x: Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), y: Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) }; }
  function covers(a, b) { const o = overlap(a, b); return o.x > 0 && o.y > 0; }
  // Share a stretch of an edge, so the pointer can cross.
  function touches(a, b) { const o = overlap(a, b); return (o.x === 0 && o.y > 0) || (o.y === 0 && o.x > 0); }
  function gap(a, b) { const o = overlap(a, b); return Math.hypot(Math.max(0, -o.x), Math.max(0, -o.y)); }

  // The place nearest to `want` where `m` touches one of `others` and covers
  // none. Along the shared edge it stays where it was dropped, and lines up
  // (start, middle, end) only within `tol`.
  function snap(m, want, others, tol) {
    if (!others.length) return { x: 0, y: 0 };
    const me = logical(m);
    const along = (v, from, size, mine) => {
      for (const c of [from, from + size - mine, from + Math.round((size - mine) / 2)]) if (Math.abs(v - c) <= tol) return c;
      const min = Math.round(Math.min(size, mine) / 8);      // enough edge to cross
      return Math.round(Math.max(from - mine + min, Math.min(from + size - min, v)));
    };
    let best = null;
    const boxes = others.map((o) => rect(o));
    for (const o of boxes) {
      for (const c of [
        { x: o.x + o.w, y: along(want.y, o.y, o.h, me.h) }, { x: o.x - me.w, y: along(want.y, o.y, o.h, me.h) },
        { x: along(want.x, o.x, o.w, me.w), y: o.y + o.h }, { x: along(want.x, o.x, o.w, me.w), y: o.y - me.h },
      ]) {
        const d = Math.hypot(c.x - want.x, c.y - want.y);
        if ((!best || d < best.d) && !boxes.some((b) => covers(rect(m, c), b))) best = { x: c.x, y: c.y, d };
      }
    }
    if (best) return { x: best.x, y: best.y };
    const far = boxes.reduce((a, b) => b.x + b.w > a.x + a.w ? b : a);   // no free edge: right of all
    return { x: far.x + far.w, y: far.y };
  }
  // Screens may not overlap or float. Start at `anchor`, add the nearest one
  // each time, and move only those that do not fit. The top left becomes 0, 0,
  // because X11 apps lose the pointer at negative positions.
  function repair(list, anchor, moved) {
    let left = list.filter(isOn);
    if (!left.length) return list;
    const start = left.find((m) => m.name === anchor) ?? left.find((m) => m.name !== moved) ?? left[0];
    const done = [start];
    left = left.filter((m) => m !== start);
    while (left.length) {
      const dist = (m) => Math.min(...done.map((d) => gap(rect(m), rect(d)))) - (m.name === moved ? 0.5 : 0);
      const m = left.reduce((a, b) => dist(b) < dist(a) ? b : a);
      const r = rect(m), boxes = done.map((d) => rect(d));
      if (boxes.some((b) => covers(r, b)) || !boxes.some((b) => touches(r, b))) Object.assign(m, snap(m, { x: m.x, y: m.y }, done, 0));
      done.push(m);
      left = left.filter((o) => o !== m);
    }
    const x0 = Math.min(...done.map((m) => m.x)), y0 = Math.min(...done.map((m) => m.y));
    for (const m of done) { m.x -= x0; m.y -= y0; }
    return list;
  }
  // A copy of `list` with `fields` set on one screen, and the rest made to
  // fit: other screens keep their places as far as possible. Returns null
  // when no screen would be left.
  function edited(list, name, fields, anchor) {
    const old = list.find((m) => m.name === name);
    const next = list.map((m) => Object.assign({}, m, m.name === name ? fields : {}));
    const m = next.find((o) => o.name === name);
    if (!old || !m) return null;
    if (fields.width !== undefined) m.scale = nearest(scales(m), m.scale);
    // A mirror needs a screen that is on and is not a mirror itself.
    for (const o of next) if (o.mirror && !isOn(next.find((t) => t.name === o.mirror))) o.mirror = "";
    if (!next.some(isOn)) return null;
    if (isOn(old) && isOn(m)) {
      // It grew or shrank: screens to the right and below move along.
      const a = rect(old), b = logical(m);
      for (const o of next) {
        if (o === m || !isOn(o) || fields.x !== undefined) continue;
        if (o.x >= a.x + a.w) o.x += b.w - a.w;
        if (o.y >= a.y + a.h) o.y += b.h - a.h;
      }
    } else if (isOn(m) && fields.x === undefined) {
      // It comes back: its old place if that is free, else right of all.
      const boxes = next.filter((o) => o !== m && isOn(o)).map((o) => rect(o));
      if (boxes.some((b) => covers(rect(m), b))) {
        const far = boxes.reduce((a, b) => b.x + b.w > a.x + a.w ? b : a);
        m.x = far.x + far.w; m.y = far.y;
      }
    }
    return repair(next, anchor, name);
  }
  // Where `name` goes for "left", "right", "above" or "below" another screen.
  function beside(list, name, other, side) {
    const me = logical(list.find((m) => m.name === name)), o = rect(list.find((m) => m.name === other));
    return side === "left" ? { x: o.x - me.w, y: o.y } : side === "right" ? { x: o.x + o.w, y: o.y }
         : side === "above" ? { x: o.x, y: o.y - me.h } : { x: o.x, y: o.y + o.h };
  }
  // The screen it touches and on which side: { other, side }, or null.
  function sideOf(list, name) {
    const m = list.find((o) => o.name === name);
    if (!isOn(m)) return null;
    const r = rect(m);
    for (const t of list) {
      if (t === m || !isOn(t)) continue;
      const o = rect(t);
      if (!touches(r, o)) continue;
      return { other: t.name, side: r.x + r.w === o.x ? "left" : r.x === o.x + o.w ? "right" : r.y + r.h === o.y ? "above" : "below" };
    }
    return null;
  }

  // Every place next to another screen: [{ other, side, text }].
  function places(list, name) {
    const out = [];
    for (const o of list) if (isOn(o) && o.name !== name)
      for (const s of ["left", "right", "above", "below"]) out.push({ other: o.name, side: s, text: ({ left: "Left of ", right: "Right of ", above: "Above ", below: "Below " })[s] + o.name });
    return out;
  }
  function placeIndex(list, name) { const at = sideOf(list, name); return places(list, name).findIndex((p) => p.other === at?.other && p.side === at?.side); }
  // The fields for a new size, with the refresh rate nearest to the current one.
  function sized(m, p) { return { width: p.w, height: p.h, refresh: nearest(rates(m, p.w, p.h), m.refresh) }; }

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
    for (const m of next.filter(isOn).sort((a, b) => lap(a) - lap(b))) {
      if (done.some((d) => covers(rect(m), rect(d)))) {
        m.x = Math.max(...done.map((d) => rect(d).x + rect(d).w)); m.y = done[0].y; moved = m.name;
      }
      done.push(m);
    }
    const key = JSON.stringify(monitors.map((m) => [m.name, m.x, m.y, m.scale, m.width]));
    if (!moved || key === untangled) return;
    untangled = key;
    apply(repair(next, done[0].name, moved), "Layout");
  }

  // ---- apply, keep, revert ----
  property string lastChange: ""
  // Change one screen at once (display panel).
  function change(name, fields, anchor) {
    const next = edited(monitors, name, fields, anchor);
    return next ? apply(next, name + " changed") : false;
  }
  // True when `next` differs from the live layout only in positions.
  function movesOnly(next) {
    return next.length === monitors.length && next.every((a) => {
      const b = monitors.find((m) => m.name === a.name);
      return b && !a.disabled === !b.disabled && a.mirror === b.mirror && a.width === b.width && a.height === b.height
        && Math.abs(a.refresh - b.refresh) < 0.02 && sameScale(a.scale, b.scale) && a.transform === b.transform && a.vrrRule === b.vrrRule;
    });
  }
  // True when `next` needs no KEEP: screens only move or turn off. With a
  // wait, KEEP was easy to miss (its card can sit on the screen that turned
  // off) and the screen came back after 15 s. A pulled cable still turns the
  // hidden screens on (hypr/monitors.lua).
  function safe(next) {
    return next.some(isOn) && movesOnly(next.map((a) => {
      const b = monitors.find((m) => m.name === a.name);
      return a.disabled && b ? Object.assign({}, b, { x: a.x, y: a.y }) : a;
    }));
  }
  // True when `next` is the live layout. Only relative places count.
  function same(next) {
    const edge = (l) => { const on = l.filter(isOn); return { x: Math.min(...on.map((m) => m.x)), y: Math.min(...on.map((m) => m.y)) }; };
    const a = edge(next), b = edge(monitors);
    return movesOnly(next) && next.filter(isOn).every((m) => { const o = monitors.find((l) => l.name === m.name); return m.x - a.x === o.x - b.x && m.y - a.y === o.y - b.y; });
  }
  // Apply a whole layout (Settings saves several changes at once).
  function apply(next, what) {
    if (!next.some(isOn)) return false;                      // never lose the last screen
    const now = !pendingConfirm && safe(next);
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
      .concat(list.map(rule), keptLines.filter((l) => !list.some((m) => m.name === l.name)).map((l) => l.line));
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
