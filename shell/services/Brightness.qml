pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness per output.
// - Laptop panel: backlight through brightnessctl. sysfs has no change events,
//   so the key binds call `qs -c datum ipc call osd brightness` after a change.
// - External monitors: DDC/CI through ddcutil (VCP 0x10). Each call takes
//   about 0.7 s, so writes are debounced and run one at a time.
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
  function nudgePrimary(d) {
    const n = Screens.primary?.name ?? "";
    if (external[n]) setExternal(n, external[n].value + d); else if (percent >= 0) set(percent + d);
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
    const e = Object.assign({}, external); e[name] = Object.assign({}, e[name], { value: v }); external = e;
    const p = Object.assign({}, pending); p[name] = v; pending = p;
    ddcTimer.restart();
  }
  Timer { id: ddcTimer; interval: 250; onTriggered: root.flush() }
  function flush() {
    if (ddcWrite.running) return;               // ddcWrite.onExited flushes again
    const names = Object.keys(pending);
    if (!names.length) return;
    const n = names[0], v = pending[n];
    const p = Object.assign({}, pending); delete p[n]; pending = p;
    ddcWrite.command = ["ddcutil", "--bus", String(external[n].bus), "--noverify", "setvcp", "10", String(v)];
    ddcWrite.running = true;
  }
  Process { id: ddcWrite; onExited: root.flush() }

  // Find monitors and their I2C bus once: "I2C bus: /dev/i2c-3" then
  // "DRM connector: card1-HDMI-A-1".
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
          if (bus && out) found[out] = { bus: parseInt(bus), value: -1 };
        }
        root.external = found;
        root.readNext(Object.keys(found));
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
