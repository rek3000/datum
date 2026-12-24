pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Per-screen colour matrix through datum-ctm (ctm/). The display hardware
// applies it, like Plasma's software brightness and Night Light: no GPU
// pass, no effect on screenshots. One matrix per screen combines the night
// filter (Night.qml) and software brightness (Brightness.qml).
// If the shell exits, datum-ctm exits and Hyprland restores the identity.
Singleton {
  id: root
  readonly property string bin: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/datum/datum-ctm"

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
    running: true
    stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()) }
    onStarted: root.send()
    onExited: (code) => { console.warn("datum: datum-ctm exited", code); restart.start(); }
  }
  Timer { id: restart; interval: 3000; onTriggered: proc.running = true }

  Connections { target: Night; function onActiveChanged() { root.update(); } function onTemperatureChanged() { root.update(); } }
  Connections { target: Brightness; function onSoftChanged() { root.update(); } }
  Connections { target: Quickshell; function onScreensChanged() { root.update(); } }
}
