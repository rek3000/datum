pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night filter, like Plasma's Night Light: warms the whole screen through a
// Hyprland screen shader (no extra packages). On by hand, or on a schedule
// (default 19:00 to 07:00). Settings live in ~/.local/state/datum/night.json.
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
  function toMin(s) { const p = s.split(":"); return parseInt(p[0]) * 60 + parseInt(p[1] || 0); }

  // ---- persistence ----
  readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/night.json"
  property bool loaded: false
  FileView {
    id: store
    path: root.stateFile
    blockLoading: true
    printErrors: false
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
  readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/datum"
  function apply() {
    if (!active) { setShader(""); return; }
    const [r, g, b] = rgb(temperature);
    const path = runDir + "/night-" + temperature + ".frag";
    const src = "#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nuniform sampler2D tex;\nout vec4 fragColor;\n"
              + "void main() {\n  vec4 c = texture(tex, v_texcoord);\n"
              + "  fragColor = vec4(c.rgb * vec3(" + r.toFixed(4) + ", " + g.toFixed(4) + ", " + b.toFixed(4) + "), c.a);\n}\n";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s" "$3" > "$2" && hyprctl eval "hl.config({ decoration = { screen_shader = \\"$2\\" } })" >/dev/null',
                             "sh", runDir, path, src]);
  }
  function setShader(path) {
    Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ decoration = { screen_shader = "' + path + '" } })']);
  }
  // `qs -c datum ipc call night on|off|toggle|status`
  IpcHandler {
    target: "night"
    function on(): void { root.enabled = true; }
    function off(): void { root.enabled = false; }
    function toggle(): void { root.enabled = !root.enabled; }
    function status(): string { return JSON.stringify({ enabled: root.enabled, scheduled: root.scheduled, active: root.active, temperature: root.temperature }); }
  }
  // A Hyprland config reload resets screen_shader; put the filter back.
  Connections { target: Compositor; function onConfigReloaded() { root.apply(); } }
}
