import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Idle timers, battery warnings (settings.json power.*, the shell follows
// at once), power profile (power-profiles-daemon), and the lid action
// (logind, read-only here: it needs root and is shared with Plasma).
Page {
  id: root
  readonly property var steps: [0, 60, 120, 180, 270, 300, 330, 600, 900, 1200, 1800, 3600]
  function fmt(s) { return s === 0 ? "NEVER" : s < 60 ? s + " S" : (s % 60 ? Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") : s / 60 + " MIN"); }
  function stepTime(key, d) {
    const cur = Settings.value("power." + key), i = steps.indexOf(cur);
    const j = Math.max(0, Math.min(steps.length - 1, (i < 0 ? steps.findIndex((v) => v > cur) : i) + d));
    Settings.set("power." + key, steps[j]);
  }

  property string profile: ""
  property var profiles: []
  Process {
    id: pp
    running: true
    command: ["sh", "-c", "powerprofilesctl get; powerprofilesctl list | sed -n 's/^[* ] *\\([a-z-]*\\):$/\\1/p'"]
    stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); root.profile = l[0] ?? ""; root.profiles = l.slice(1).reverse(); } }
  }
  Process { id: ppSet; onExited: pp.running = true }
  // Battery from sysfs: the Power service would also send the shell's
  // low-battery notifications a second time from this process.
  property string battery: ""
  Process {
    running: true
    command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do echo \"$(cat $b/capacity) % · $(cat $b/status)\"; break; done"]
    stdout: StdioCollector { onStreamFinished: root.battery = text.trim().toUpperCase() }
  }
  property string lid: ""
  Process {
    running: true
    command: ["sh", "-c", "cat /etc/systemd/logind.conf /etc/systemd/logind.conf.d/*.conf 2>/dev/null | sed -n 's/^HandleLidSwitch=//p' | tail -1"]
    stdout: StdioCollector { onStreamFinished: root.lid = (text.trim() || "suspend").toUpperCase() }
  }

  component TimeRow: SettingRow {
    id: tr
    property string key
    value: root.fmt(Settings.value("power." + key))
    Stepper { textWidth: 90; text: root.fmt(Settings.value("power." + tr.key)); onStep: (d) => root.stepTime(tr.key, d) }
  }

  Section { tag: "A"; name: "WHEN IDLE"; note: "VIDEO AND PRESENTATIONS PAUSE THESE" }
  TimeRow { label: "Dim screens"; key: "dim" }
  TimeRow { label: "Lock"; key: "lock" }
  TimeRow { label: "Screens off"; key: "off" }
  TimeRow { label: "Suspend"; key: "suspend"; hint: "Off by default. The lid and the session menu still suspend." }

  Section { tag: "B"; name: "BATTERY"; note: root.battery || "NO BATTERY" }
  SettingRow {
    label: "Low warning"
    Stepper { textWidth: 90; text: Settings.value("power.low") + " %"; onStep: (d) => Settings.set("power.low", Math.max(Settings.value("power.critical") + 5, Math.min(40, Settings.value("power.low") + d * 5))) }
  }
  SettingRow {
    label: "Critical warning"
    Stepper { textWidth: 90; text: Settings.value("power.critical") + " %"; onStep: (d) => Settings.set("power.critical", Math.max(2, Math.min(Settings.value("power.low") - 5, Settings.value("power.critical") + d))) }
  }

  Section { tag: "C"; name: "SYSTEM" }
  SettingRow {
    label: "Power profile"
    hint: "power-profiles-daemon. Shared with Plasma."
    dim: !root.profiles.length
    Choice {
      options: root.profiles.map((p) => ({ label: p.toUpperCase(), value: p }))
      current: root.profile
      onPicked: (v) => { ppSet.command = ["powerprofilesctl", "set", v]; ppSet.running = true; }
    }
  }
  SettingRow {
    label: "Lid closed"
    hint: "Set by logind for both sessions (/etc/systemd/logind.conf, needs root)."
    value: root.lid
  }
}
