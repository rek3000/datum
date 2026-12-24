pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Per-screen colour matrix through datum-ctm (ctm/). The display hardware
// applies it, like Plasma's software brightness and Night Light: no GPU
// pass, no effect on screenshots. One matrix per screen combines the night
// filter (Night.qml) and software brightness (Brightness.qml).
// datum-ctm runs only while some screen needs a non-identity matrix. When it
// stops (or the shell exits), Hyprland restores the identity, so the normal
// case adds nothing to the display pipeline.
Singleton {
  id: root
  readonly property string bin: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/datum/datum-ctm"

  readonly property bool needed: Night.active || Object.keys(Brightness.soft).some((k) => Brightness.soft[k] < 100)

  function matrixFor(name) {
    const n = Night.active ? Night.rgb(Night.temperature) : [1, 1, 1];
    const k = (Brightness.soft[name] ?? 100) / 100;
    return [n[0] * k, 0, 0, 0, n[1] * k, 0, 0, 0, n[2] * k];
  }
  function update() { debounce.restart(); }
  function send() {
    if (!proc.running) return;
    for (const s of Quickshell.screens)
      proc.write(s.name + " " + matrixFor(s.name).map((x) => x.toFixed(4)).join(" ") + "\n");
  }

  Timer { id: debounce; interval: 30; onTriggered: root.send() }
  Process {
    id: proc
    command: [root.bin]
    stdinEnabled: true
    running: root.needed
    stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()) }
    onStarted: root.send()
    onExited: (code) => { if (root.needed) { console.warn("datum: datum-ctm exited", code); restart.start(); } }
  }
  Timer { id: restart; interval: 3000; onTriggered: proc.running = Qt.binding(() => root.needed) }

  Connections { target: Night; function onActiveChanged() { root.update(); } function onTemperatureChanged() { root.update(); } }
  Connections { target: Brightness; function onSoftChanged() { root.update(); } }
  Connections { target: Quickshell; function onScreensChanged() { root.update(); } }
}
