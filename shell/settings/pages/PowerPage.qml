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
  stub: [["STATE", root.battery.split(" · ")[1] ?? "AC"]]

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

  // Charge limit: UPower writes it to the battery and keeps it over a restart.
  // On and off need no password. The percentage does: it is a system file
  // (scripts/charge-limit.sh), read when UPower starts.
  property bool limitOk: false
  property bool limitAny: false         // the battery takes a percentage
  property int limitAt: 0               // UPower's percentage, also while off
  property int limitNow: 0              // what the control shows: 0 is off
  readonly property string eachBattery: "d=org.freedesktop.UPower; i=$d.Device; get() { busctl get-property $d $o $i $1 2>/dev/null | cut -d' ' -f2; }; "
    + "for o in $(busctl call $d /org/freedesktop/UPower $d EnumerateDevices 2>/dev/null | grep -o '/[^\"]*/battery_[^\"]*'); do [ \"$(get ChargeThresholdSupported)\" = true ] || continue; "
  Process {
    id: limitGet
    running: true
    command: ["sh", "-c", root.eachBattery + "echo $(get ChargeThresholdEnabled) $(get ChargeEndThreshold) $(get ChargeThresholdSettingsSupported); break; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        const v = text.trim().split(" "), at = parseInt(v[1]);
        root.limitOk = v[0] !== "";
        root.limitAny = (parseInt(v[2]) & 2) !== 0 && at > 0 && at < 100;   // bit 2: an end percentage
        root.limitAt = root.limitAny ? at : 1;
        root.limitNow = v[0] === "true" ? root.limitAt : 0;
      }
    }
  }
  Process {
    id: limitSet
    onExited: (code) => { if (code) Status.show("The charge limit did not change"); limitGet.running = true; }
  }
  function setLimit(v) {
    if (limitSet.running) return;       // the password prompt is still open
    const system = v > 0 && v !== limitAt;
    limitNow = v;
    limitSet.exec(["sh", "-c", (system ? "pkexec sh \"$2\" \"$3\" || exit 1; " : "")
      + eachBattery + "busctl call $d $o $i EnableChargeThreshold b $1 || exit 1; done",
      "sh", String(v > 0), Quickshell.shellPath("../scripts/charge-limit.sh"), String(v)]);
    Status.show("Charge limit · " + (v === 0 ? "off" : limitAny ? v + " %" : "on"));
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

  Section { name: "PROFILE" }
  SettingRow {
    label: "Power profile"
    dim: !root.profiles.length
    Choice {
      options: root.profiles.map((p) => ({ label: p === "power-saver" ? "SAVER" : p.toUpperCase(), value: p }))
      current: root.profile
      onPicked: (v) => { ppSet.command = ["powerprofilesctl", "set", v]; ppSet.running = true; root.profile = v; Status.show("Power profile · " + v); }
    }
  }

  Section { name: "WHEN IDLE" }
  TimeRow { label: "Dim the screen"; key: "dim"; hint: "Video and calls stop these timers." }
  TimeRow { label: "Lock"; key: "lock" }
  TimeRow { label: "Turn screens off"; key: "off" }
  TimeRow { label: "Sleep"; key: "suspend"; base: [0, 900, 1800, 3600]; hint: "Closing the lid and the session menu still put the laptop to sleep." }
  SettingRow {
    label: "When the lid closes"
    hint: "Set by the system for both sessions. Needs an administrator."
    value: root.lid
  }

  Section { name: "BATTERY"; note: root.battery ? "" : "NO BATTERY" }
  SettingRow {
    label: "Charge limit"
    visible: root.battery !== ""
    dim: !root.limitOk
    hint: !root.limitOk ? "This battery has no limit that DATUM can set."
      : "Stops charging early so that the battery lasts longer." + (root.limitAny ? " A new percentage needs your password." : "")
    say: root.limitNow === 0 ? "off" : root.limitAny ? root.limitNow + " %" : "on"
    Choice {
      options: {
        if (!root.limitAny) return [{ label: "OFF", value: 0 }, { label: "ON", value: 1 }];
        const v = [60, 70, 80, 90];
        if (!v.includes(root.limitAt)) v.push(root.limitAt);
        v.sort((a, b) => a - b);
        return [{ label: "OFF", value: 0 }].concat(v.map((p, i, a) => ({ label: i === a.length - 1 ? p + " %" : String(p), value: p })));
      }
      current: root.limitNow
      onPicked: (v) => root.setLimit(v)
    }
  }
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
}
