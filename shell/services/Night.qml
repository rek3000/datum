pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night filter, like Plasma's Night Light: warms every screen through the
// colour matrix in services/Ctm.qml. On by hand, or on a schedule
// (default 19:00 to 07:00). `from` and `to` may be "sunset" and "sunrise",
// which follow the sun at the place in Settings > Time and place.
// Settings live in ~/.local/state/datum/night.json.
Singleton {
  id: root
  property bool enabled: false        // on now, by hand
  property bool scheduled: false      // on between `from` and `to`
  property string from: "19:00"
  property string to: "07:00"
  property int temperature: 4000      // kelvin, 2500..6500

  readonly property bool inWindow: {
    const n = Time.now, m = n.getHours() * 60 + n.getMinutes();
    const f = toMin(from), t = toMin(to);
    return f <= t ? (m >= f && m < t) : (m >= f || m < t);
  }
  readonly property bool active: enabled || (scheduled && inWindow)
  function toMin(s) {
    if (s === "sunset") return Sun.set >= 0 ? Sun.set : 19 * 60;
    if (s === "sunrise") return Sun.rise >= 0 ? Sun.rise : 7 * 60;
    const p = s.split(":"); return parseInt(p[0]) * 60 + parseInt(p[1] || 0);
  }

  // ---- persistence ----
  readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/night.json"
  property bool loaded: false
  FileView {
    id: store
    path: root.stateFile
    blockLoading: true
    printErrors: false
    atomicWrites: false                 // Settings watches this file
    onLoaded: {
      try {
        const s = JSON.parse(text());
        root.enabled = !!s.enabled; root.scheduled = !!s.scheduled;
        root.from = s.from || root.from; root.to = s.to || root.to;
        root.temperature = s.temperature || root.temperature;
      } catch (e) {}
    }
  }
  Component.onCompleted: { loaded = true; apply(); }
  function save() {
    if (!loaded) return;
    Quickshell.execDetached(["mkdir", "-p", stateFile.slice(0, stateFile.lastIndexOf("/"))]);
    store.setText(JSON.stringify({ enabled, scheduled, from, to, temperature }));
  }
  onEnabledChanged: save()
  onScheduledChanged: save()
  onFromChanged: save()
  onToChanged: save()
  onTemperatureChanged: { save(); debounce.restart(); }
  onActiveChanged: apply()

  // ---- applying ----
  // Kelvin to an RGB multiplier (Tanner Helland's fit), normalized so 6500 K = 1.
  function rgb(k) {
    const t = k / 100;
    const r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
    const g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
    const b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
    const c = (x) => Math.max(0, Math.min(255, x)) / 255;
    return [c(r), c(g), c(b)];
  }
  Timer { id: debounce; interval: 120; onTriggered: root.apply() }
  function apply() { Ctm.update(); }
  // `qs -c datum ipc call night on|off|toggle|status`
  IpcHandler {
    target: "night"
    function on(): void { root.enabled = true; }
    function off(): void { root.enabled = false; }
    function toggle(): void { root.enabled = !root.enabled; }
    // `set scheduled true`, `set from 19:30`, `set temperature 3400` (used by Settings).
    function set(key: string, value: string): void {
      if (key === "enabled") root.enabled = value === "true";
      else if (key === "scheduled") root.scheduled = value === "true";
      else if ((key === "from" || key === "to") && /^\d{1,2}:\d{2}$/.test(value)) root[key] = value;
      else if (key === "temperature") root.temperature = Math.max(2500, Math.min(6500, Math.round(parseInt(value) / 100) * 100));
    }
    function status(): string { return JSON.stringify({ enabled: root.enabled, scheduled: root.scheduled, active: root.active, temperature: root.temperature, from: root.from, to: root.to }); }
  }
}
