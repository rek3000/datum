import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."
import "../../drawings"

// Idle timers, battery warnings (settings.json power.*, the shell follows
// at once), power profile (power-profiles-daemon), and the lid action
// (logind, read-only here: it needs root and is shared with Plasma).
Page {
  id: root
  readonly property int charge: root.battery ? parseInt(root.battery) : -1
  hero: charge >= 0 ? heroC : null
  Component {
    id: heroC
    Item {
      width: parent?.width ?? 0; height: fig.height
      Figure { id: fig; caption: "Charge"; value: root.charge; unit: "%"; channel: Theme.store; critical: root.charge <= Settings.value("power.low") && root.battery.includes("DISCHARGING") }
      BatteryCell {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
        width: Math.min(300, parent.width - fig.width - 40); height: 40
        level: root.charge; charging: root.battery.includes(" · CHARGING")
        low: root.charge <= Settings.value("power.low"); critical: root.charge <= Settings.value("power.critical")
      }
    }
  }
  stub: [
    ["STATE", root.battery.split(" · ")[1] ?? "AC"],
    ["PROFILE", root.profile === "power-saver" ? "SAVER" : root.profile.toUpperCase() || "…"],
    ["LOCK", Settings.value("power.lock") ? Math.round(Settings.value("power.lock") / 60) + " MIN" : "NEVER"],
  ]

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
    stdout: StdioCollector { onStreamFinished: root.lid = ({ suspend: "Sleep", hibernate: "Hibernate", ignore: "Nothing", poweroff: "Power off", lock: "Lock" })[text.trim() || "suspend"] ?? text.trim() }
  }

  // Common idle times: every value shows at once. A value set by hand in
  // settings.json that is not in the list still shows, in its place.
  function times(key, base) {
    const cur = Settings.value("power." + key);
    const v = base.includes(cur) ? base : base.concat([cur]).sort((a, b) => a - b);
    return v.map((s) => ({ label: s === 0 ? "NEVER" : s % 60 ? Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") : String(s / 60), value: s }))
            .map((o, i, a) => i === a.length - 1 && o.value ? Object.assign(o, { label: o.label + " MIN" }) : o);
  }
  component TimeRow: SettingRow {
    id: tr
    property string key
    property var base: [0, 120, 300, 600, 900, 1800]
    readonly property int secs: Settings.value("power." + key)
    say: secs === 0 ? "never" : secs % 60 ? Math.floor(secs / 60) + ":" + String(secs % 60).padStart(2, "0") + " min" : secs / 60 + " min"
    Choice { options: root.times(tr.key, tr.base); current: Settings.value("power." + tr.key); onPicked: (v) => Settings.set("power." + tr.key, v) }
  }

  Section { name: "WHEN IDLE"; note: "VIDEO AND CALLS PAUSE" }
  TimeRow { label: "Dim the screen"; key: "dim" }
  TimeRow { label: "Lock"; key: "lock" }
  TimeRow { label: "Turn screens off"; key: "off" }
  TimeRow { label: "Sleep"; key: "suspend"; base: [0, 900, 1800, 3600]; hint: "Closing the lid and the session menu still put the laptop to sleep." }

  Section { name: "BATTERY"; note: root.battery ? "" : "NO BATTERY" }
  SettingRow {
    label: "Warn when low"
    say: Settings.value("power.low") + " %"
    Choice {
      options: [10, 15, 20, 25].map((v, i, a) => ({ label: i === a.length - 1 ? v + " %" : String(v), value: v }))
      current: Settings.value("power.low")
      onPicked: (v) => { Settings.set("power.low", v); if (Settings.value("power.critical") >= v) Settings.set("power.critical", Math.max(2, v - 5)); }
    }
  }
  SettingRow {
    label: "Warn when critical"
    say: Settings.value("power.critical") + " %"
    Choice {
      options: [3, 5, 8].map((v, i, a) => ({ label: i === a.length - 1 ? v + " %" : String(v), value: v }))
      current: Settings.value("power.critical")
      onPicked: (v) => Settings.set("power.critical", Math.min(v, Settings.value("power.low") - 2))
    }
  }

  Section { name: "PROFILE AND LID" }
  SettingRow {
    label: "Power profile"
    dim: !root.profiles.length
    Choice {
      options: root.profiles.map((p) => ({ label: p === "power-saver" ? "SAVER" : p.toUpperCase(), value: p }))
      current: root.profile
      onPicked: (v) => { ppSet.command = ["powerprofilesctl", "set", v]; ppSet.running = true; root.profile = v; Status.show("Power profile · " + v); }
    }
  }
  SettingRow {
    label: "When the lid closes"
    hint: "Set by the system for both sessions. Needs an administrator."
    value: root.lid
  }
}
