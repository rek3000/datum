import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."
import "../../drawings" as Draw
import "../../services"

// Brightness per screen and the night filter. The shell owns the hardware
// (backlight, DDC/CI, colour matrix), so this page talks to it over IPC and
// never drives a screen itself.
Page {
  id: root
  stub: [["Night", root.nightActive ? "On" : "Off"]]
  hero: root.bri.laptop >= 0 ? heroC : null
  Component {
    id: heroC
    Item {
      width: parent?.width ?? 0; height: fig.height
      Figure { id: fig; caption: "Brightness"; value: root.bri.laptop; unit: "%" }
      Draw.Sun { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 4; level: root.bri.laptop; night: root.nightActive }
    }
  }
  property var bri: ({ laptop: -1, external: {} })
  // Changes only when a screen comes or goes, so a poll never cuts a drag.
  property var outputs: []
  onBriChanged: { const o = Object.keys(bri.external ?? {}); if (o.join() !== outputs.join()) outputs = o; }
  property var night: ({ enabled: false, scheduled: false, from: "19:00", to: "07:00", temperature: 4000 })

  function ipc(args) { Quickshell.execDetached(["qs", "-c", "datum", "ipc", "call"].concat(args)); }

  // Brightness state: poll the shell while the page is open.
  Process {
    id: briStatus
    command: ["qs", "-c", "datum", "ipc", "call", "brightness", "status"]
    stdout: StdioCollector { onStreamFinished: { try { root.bri = JSON.parse(text); } catch (e) {} } }
  }
  // Polls pause for 2 s after a change, so a slow DDC write cannot show
  // the old value in between.
  Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!briStatus.running && !sender.busy && !quiet.running) briStatus.running = true }
  Timer { id: quiet; interval: 2000 }
  // Writes: one IPC call at a time, always the newest value.
  QtObject { id: sender; property bool busy: setProc.running; property var next: null }
  Process { id: setProc; onExited: root.flush() }
  function setBrightness(output, v) {
    v = Math.round(v);
    // Show the new value at once.
    const b = JSON.parse(JSON.stringify(bri));
    if (output === "laptop") b.laptop = v; else if (b.external?.[output]) b.external[output].value = v;
    bri = b; quiet.restart();
    sender.next = [output, String(v)]; flush();
  }
  function flush() {
    if (setProc.running || !sender.next) return;
    setProc.command = ["qs", "-c", "datum", "ipc", "call", "brightness", "set"].concat(sender.next);
    sender.next = null; setProc.running = true;
  }

  // Night state: the shell writes night.json; follow it.
  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/night.json"
    watchChanges: true; printErrors: false
    onFileChanged: reload()
    onLoaded: { try { root.night = Object.assign({}, root.night, JSON.parse(text())); } catch (e) {} }
  }
  // night.json has no "active": work it out the way the shell does.
  property date now: new Date()
  Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }
  // "sunset" and "sunrise" follow the sun (Settings > Time and place).
  function toMin(t) {
    if (t === "sunset") return Sun.set >= 0 ? Sun.set : 19 * 60;
    if (t === "sunrise") return Sun.rise >= 0 ? Sun.rise : 7 * 60;
    const p = String(t).split(":"); return parseInt(p[0]) * 60 + parseInt(p[1]);
  }
  function timeText(t) { return t === "sunset" || t === "sunrise" ? (t === "sunset" ? "Sunset " : "Sunrise ") + Sun.hm(toMin(t)) : t; }
  readonly property var fromOptions: ["sunset"].concat(halfHours)
  readonly property var toOptions: ["sunrise"].concat(halfHours)
  readonly property bool nightActive: {
    const m = now.getHours() * 60 + now.getMinutes(), f = toMin(night.from), t = toMin(night.to);
    return night.enabled || (night.scheduled && (f <= t ? (m >= f && m < t) : (m >= f || m < t)));
  }
  function setNight(key, value) {
    const n = Object.assign({}, night); n[key] = value; night = n;     // show at once
    ipc(["night", "set", key, String(value)]);
  }
  readonly property var halfHours: Array.from({ length: 48 }, (_, i) => String(Math.floor(i / 2)).padStart(2, "0") + (i % 2 ? ":30" : ":00"))
  function shiftTime(t, d) {
    // From sunset or sunrise, step to the nearest half hour.
    let m = t.includes(":") ? (toMin(t) + d + 1440) % 1440 : Math.round(toMin(t) / 30) * 30 % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
  }

  component Bright: Level {
    id: lv
    property string output
    property int level
    value: Math.max(0, level)
    text: level < 0 ? "--" : level
    unit: "%"
    onMoved: (v) => root.setBrightness(output, v)
    onNudged: (d) => { if (level >= 0) root.setBrightness(output, Math.max(0, Math.min(100, level + d * 5))); }
  }

  Section { name: "Screens" }
  SettingRow { visible: root.bri.laptop < 0 && !root.outputs.length; label: "No screen reports its brightness" }
  SettingRow {
    visible: root.bri.laptop >= 0
    label: "Laptop panel"
    hint: "Hardware backlight."
    Bright { output: "laptop"; level: root.bri.laptop }
  }
  Repeater {
    model: root.outputs
    SettingRow {
      required property string modelData
      readonly property var e: root.bri.external?.[modelData] ?? {}
      label: modelData
      hint: e.soft ? "This screen ignores DDC/CI. Dimmed in software." : "Hardware brightness over DDC/CI, bus " + e.bus + "."
      Bright { output: modelData; level: e.value ?? -1 }
    }
  }

  Section { name: "Night filter" }
  SettingRow {
    label: "Night filter"
    hint: "Warms every screen."
    value: !root.night.enabled && root.nightActive ? "On now by schedule" : ""
    Toggle { checked: root.night.enabled; onToggled: (c) => { root.setNight("enabled", c); Status.show("Night filter · " + (c ? "on" : "off"), () => root.setNight("enabled", !c)); } }
  }
  SettingRow {
    label: "Schedule"
    hint: "On every day between the two times. Sunset and sunrise follow the sun at your place."
    Toggle { checked: root.night.scheduled; onToggled: (c) => { root.setNight("scheduled", c); Status.show("Schedule · " + (c ? "on" : "off"), () => root.setNight("scheduled", !c)); } }
  }
  SettingRow {
    label: "From"
    dim: !root.night.scheduled
    Dropdown { textWidth: 150; text: root.timeText(root.night.from); options: root.fromOptions.map(root.timeText); index: root.fromOptions.indexOf(root.night.from)
      onStep: (d) => root.setNight("from", root.shiftTime(root.night.from, d * 30)); onPicked: (i) => root.setNight("from", root.fromOptions[i]) }
  }
  SettingRow {
    label: "To"
    dim: !root.night.scheduled
    Dropdown { textWidth: 150; text: root.timeText(root.night.to); options: root.toOptions.map(root.timeText); index: root.toOptions.indexOf(root.night.to)
      onStep: (d) => root.setNight("to", root.shiftTime(root.night.to, d * 30)); onPicked: (i) => root.setNight("to", root.toOptions[i]) }
  }
  SettingRow {
    label: "Warmth"
    hint: "2500 K is warmest, 6500 K is neutral."
    // Marker, red as in the bar's panel: left is warm, right is neutral.
    Level {
      mode: "marker"; accent: true
      value: (root.night.temperature - 2500) / 40
      text: root.night.temperature; unit: "K"
      onMoved: (v) => root.setNight("temperature", Math.round((2500 + v * 40) / 100) * 100)
      onNudged: (d) => root.setNight("temperature", Math.max(2500, Math.min(6500, root.night.temperature + d * 100)))
    }
  }
}
