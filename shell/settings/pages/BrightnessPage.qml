import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."

// Brightness per screen and the night filter. The shell owns the hardware
// (backlight, DDC/CI, colour matrix), so this page talks to it over IPC and
// never drives a screen itself.
Page {
  id: root
  property var bri: ({ laptop: -1, external: {} })
  property var night: ({ enabled: false, scheduled: false, from: "19:00", to: "07:00", temperature: 4000, active: false })

  function ipc(args) { Quickshell.execDetached(["qs", "-c", "datum", "ipc", "call"].concat(args)); }

  // Brightness state: poll the shell while the page is open.
  Process {
    id: briStatus
    command: ["qs", "-c", "datum", "ipc", "call", "brightness", "status"]
    stdout: StdioCollector { onStreamFinished: { try { root.bri = JSON.parse(text); } catch (e) {} } }
  }
  Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!briStatus.running && !sender.busy) briStatus.running = true }
  // Writes: one IPC call at a time, always the newest value.
  QtObject { id: sender; property bool busy: setProc.running; property var next: null }
  Process { id: setProc; onExited: root.flush() }
  function setBrightness(output, v) { sender.next = [output, String(Math.round(v))]; flush(); }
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
  function setNight(key, value) {
    const n = Object.assign({}, night); n[key] = value; night = n;     // show at once
    ipc(["night", "set", key, String(value)]);
  }
  function shiftTime(t, d) {
    const p = t.split(":"); let m = (parseInt(p[0]) * 60 + parseInt(p[1]) + d + 1440) % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
  }

  component Level: Row {
    id: lv
    property string output
    property int value
    spacing: 12
    Fader { width: 260; anchors.verticalCenter: parent.verticalCenter; value: Math.max(0, lv.value); accent: false; onMoved: (v) => root.setBrightness(lv.output, v) }
    Label { width: 32; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: lv.value < 0 ? "--" : lv.value }
  }

  Section { tag: "A"; name: "SCREENS" }
  SettingRow {
    visible: root.bri.laptop >= 0
    label: "eDP-1"
    hint: "Laptop panel."
    value: "BACKLIGHT"
    Level { output: "eDP-1"; value: root.bri.laptop }
  }
  Repeater {
    model: Object.keys(root.bri.external ?? {})
    SettingRow {
      required property string modelData
      readonly property var e: root.bri.external[modelData]
      label: modelData
      hint: e.soft ? "This screen ignores DDC/CI writes. Dimmed in software, like Plasma." : "Hardware brightness over DDC/CI. About 0.1 s per step."
      value: e.soft ? "SOFTWARE" : "DDC/CI · BUS " + e.bus
      Level { output: modelData; value: e.value ?? -1 }
    }
  }

  Section { tag: "B"; name: "NIGHT FILTER"; note: root.night.active ? "ON NOW · " + root.night.temperature + " K" : "OFF NOW" }
  SettingRow {
    label: "Night filter"
    hint: "Warms every screen. Applied by the display hardware, never in screenshots."
    value: root.night.enabled ? "ON BY HAND" : ""
    Toggle { checked: root.night.enabled; onToggled: (c) => root.setNight("enabled", c) }
  }
  SettingRow {
    label: "Schedule"
    hint: "On every day between the two times."
    value: root.night.scheduled ? root.night.from + " – " + root.night.to : "OFF"
    Toggle { checked: root.night.scheduled; onToggled: (c) => root.setNight("scheduled", c) }
  }
  SettingRow {
    label: "From"
    dim: !root.night.scheduled
    Stepper { textWidth: 90; text: root.night.from; onStep: (d) => root.setNight("from", root.shiftTime(root.night.from, d * 30)) }
  }
  SettingRow {
    label: "To"
    dim: !root.night.scheduled
    Stepper { textWidth: 90; text: root.night.to; onStep: (d) => root.setNight("to", root.shiftTime(root.night.to, d * 30)) }
  }
  SettingRow {
    label: "Warmth"
    hint: "2500 K is warmest, 6500 K is neutral."
    value: root.night.temperature + " K"
    Fader {
      width: 260
      value: (root.night.temperature - 2500) / 40
      accent: false
      onMoved: (v) => root.setNight("temperature", Math.round((2500 + v * 40) / 100) * 100)
    }
  }
}
