pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness per output.
// - Laptop panel: backlight through brightnessctl. sysfs has no change events,
//   so the key binds call `qs -c datum ipc call osd brightness` after a change.
// - External monitors: DDC/CI through ddcutil (VCP 0x10). Each call takes
//   about 0.1 s, so writes run one at a time with the newest value.
// - Monitors that answer DDC/CI reads but ignore writes (the IP2407SG in
//   its default OSD mode; User mode accepts them)
//   fall back to software dimming: a colour matrix on that screen
//   (services/Ctm.qml), like Plasma's software brightness. Found on the
//   first write of a session. Levels: ~/.local/state/datum/brightness.json.
Singleton {
  id: root
  property int percent: -1          // laptop backlight, -1: none found
  signal changed()

  // outputName -> { bus, value } for monitors that answer DDC/CI
  property var external: ({})
  property bool ddcReady: false

  // Brightness shown in the bar: the primary screen's.
  readonly property int primaryValue: {
    const n = Screens.primary?.name ?? "";
    if (external[n]) return external[n].value;
    return percent;
  }
  function nudgePrimary(d) { setPrimary(primaryValue + d); }
  function setPrimary(v) {
    const n = Screens.primary?.name ?? "";
    if (external[n]) setExternal(n, v);
    else if (missing.includes(n)) look();        // not the laptop's backlight instead
    else if (percent >= 0) set(v);
  }

  function refresh() { if (!proc.running) proc.running = true; }
  function set(p) {
    p = Math.max(1, Math.min(100, Math.round(p)));   // never fully black
    percent = p;
    Quickshell.execDetached(["brightnessctl", "-q", "set", p + "%"]);
  }

  // ---- DDC/CI ----
  property var pending: ({})        // outputName -> value waiting to be written
  function setExternal(name, v) {
    if (!external[name]) return;
    v = Math.max(0, Math.min(100, Math.round(v)));
    if (external[name].soft) { setSoft(name, v); return; }
    const e = Object.assign({}, external); e[name] = Object.assign({}, e[name], { value: v }); external = e;
    const p = Object.assign({}, pending); p[name] = v; pending = p;
    flush();
  }
  // Writes stream while the slider moves: one ddcutil call at a time (about
  // 0.1 s), always with the newest value. The first write of a session is
  // verified (about 0.7 s) to find monitors that ignore writes, later ones
  // skip the read-back.
  property var verified: ({})
  function flush() {
    if (ddcWrite.running) return;               // ddcWrite.onExited flushes again
    const names = Object.keys(pending);
    if (!names.length) return;
    const n = names[0], v = pending[n];
    const p = Object.assign({}, pending); delete p[n]; pending = p;
    if (!external[n]) { flush(); return; }      // unplugged meanwhile
    ddcWrite.target = n; ddcWrite.value = v;
    ddcWrite.command = ["ddcutil", "--bus", String(external[n].bus)]
      .concat(verified[n] ? ["--noverify"] : []).concat(["setvcp", "10", String(v)]);
    ddcWrite.running = true;
  }
  Process {
    id: ddcWrite
    property string target: ""
    property int value: 0
    // ddcutil verifies each write; a monitor that ignores writes fails here.
    onExited: (code) => {
      if (code !== 0 && root.external[target]) {
        console.warn("datum: " + target + " ignores DDC/CI writes; using software dimming");
        root.markSoft(target);
        root.setSoft(target, value);
      } else if (code === 0 && !root.verified[target]) {
        const ok = Object.assign({}, root.verified); ok[target] = true; root.verified = ok;
      }
      root.flush();
    }
  }

  // ---- software dimming ----
  // outputName -> level 0..100 (100 = no dimming)
  property var soft: ({})
  readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/brightness.json"
  FileView {
    id: store
    path: root.stateFile
    blockLoading: true
    printErrors: false
    onLoaded: { try { const s = JSON.parse(text()); root.soft = s.soft || {}; } catch (e) {} }
  }
  function saveState() {
    Quickshell.execDetached(["mkdir", "-p", stateFile.slice(0, stateFile.lastIndexOf("/"))]);
    store.setText(JSON.stringify({ soft }));
  }
  function markSoft(n) {
    const e = Object.assign({}, external); e[n] = Object.assign({}, e[n], { soft: true, value: soft[n] ?? 100 }); external = e;
    saveState();
  }
  function setSoft(n, v) {
    v = Math.max(10, Math.min(100, Math.round(v)));      // never darker than 10 %
    const s = Object.assign({}, soft); s[n] = v; soft = s;
    const e = Object.assign({}, external); if (e[n]) { e[n] = Object.assign({}, e[n], { value: v }); external = e; }
    saveState();
  }

  // `qs -c datum ipc call brightness set <output> <0-100>` / `status`
  IpcHandler {
    target: "brightness"
    function set(output: string, value: int): void {
      if (root.external[output]) root.setExternal(output, value); else root.set(value);
    }
    function status(): string { return JSON.stringify({ laptop: root.percent, external: root.external, ddcReady: root.ddcReady }); }
  }

  // Find monitors and their I2C bus: "I2C bus: /dev/i2c-3" then
  // "DRM connector: card1-HDMI-A-1". A monitor that is still waking up (login)
  // does not answer, so a missing one is looked for again after 3, 10 and 30 s,
  // when a screen is plugged in, and when its brightness is changed.
  readonly property var missing: Quickshell.screens.map((s) => s.name).filter((n) => !/^(eDP|LVDS|DSI)/.test(n) && !external[n])
  property int tries: 0
  function look() { if (!detect.running) detect.running = true; }
  Timer {
    id: again
    interval: [3000, 10000, 30000][root.tries] ?? 30000
    onTriggered: { root.tries += 1; root.look(); }
  }
  Connections {
    target: Compositor
    function onMonitorsChanged() { root.tries = 0; again.restart(); }
  }
  Process {
    id: detect
    running: true
    command: ["ddcutil", "detect", "--brief"]
    stdout: StdioCollector {
      onStreamFinished: {
        const found = {};
        for (const block of text.split(/\n\s*\n/)) {
          if (/Invalid display/.test(block)) continue;
          const bus = (block.match(/\/dev\/i2c-(\d+)/) || [])[1];
          const out = (block.match(/DRM connector:\s+card\d+-(\S+)/) || [])[1];
          // A screen left dimmed in software stays in software. Otherwise the
          // first write of each session tries DDC/CI again, so a monitor whose
          // OSD setting is fixed gets hardware brightness back.
          if (bus && out && root.external[out]) found[out] = Object.assign({}, root.external[out], { bus: parseInt(bus) });
          else if (bus && out) found[out] = (root.soft[out] ?? 100) < 100
            ? { bus: parseInt(bus), soft: true, value: root.soft[out] ?? 100 }
            : { bus: parseInt(bus), value: -1 };
        }
        // A known monitor that did not answer this time stays while plugged in.
        const on = Quickshell.screens.map((s) => s.name);
        for (const n in root.external) if (!found[n] && on.includes(n)) found[n] = root.external[n];
        root.external = found;
        root.readNext(Object.keys(found).filter((n) => !found[n].soft && found[n].value < 0));
        if (root.missing.length && root.tries < 3) again.restart();
      }
    }
  }
  // Read current values one monitor at a time.
  property var readQueue: []
  function readNext(list) { if (list) readQueue = list; if (!readQueue.length || ddcRead.running) { ddcReady = true; return; }
    const n = readQueue[0]; readQueue = readQueue.slice(1);
    ddcRead.target = n;
    ddcRead.command = ["ddcutil", "--bus", String(external[n].bus), "--terse", "getvcp", "10"];
    ddcRead.running = true;
  }
  Process {
    id: ddcRead
    property string target: ""
    stdout: StdioCollector {
      onStreamFinished: {
        // "VCP 10 C 60 100"
        const f = text.trim().split(/\s+/);
        const v = parseInt(f[3]), max = parseInt(f[4]) || 100;
        if (!isNaN(v)) { const e = Object.assign({}, root.external); e[ddcRead.target] = Object.assign({}, e[ddcRead.target], { value: Math.round(100 * v / max) }); root.external = e; }
      }
    }
    onExited: root.readNext()
  }

  Process {
    id: proc
    command: ["brightnessctl", "-m"]   // amdgpu_bl2,backlight,65535,100%,65535
    stdout: StdioCollector {
      onStreamFinished: {
        const p = parseInt((text.split(",")[3] || "").replace("%", ""));
        if (!isNaN(p)) { root.percent = p; root.changed(); }
      }
    }
  }
  Component.onCompleted: refresh()
}
