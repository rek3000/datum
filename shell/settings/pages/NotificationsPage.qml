import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Do not disturb (the shell's switch, over IPC), its automatic rules and
// schedule, history size, and apps whose popups are muted (settings.json).
Page {
  id: root
  property var st: ({ dnd: false, auto: "", history: 0 })
  property var apps: []
  function ipc(args) { Quickshell.execDetached(["qs", "-c", "datum", "ipc", "call", "notifs"].concat(args)); poll.restart(); }
  Process {
    id: status
    command: ["qs", "-c", "datum", "ipc", "call", "notifs", "status"]
    stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text); } catch (e) {} } }
  }
  Process {
    id: appsProc
    command: ["qs", "-c", "datum", "ipc", "call", "notifs", "apps"]
    stdout: StdioCollector { onStreamFinished: { try { root.apps = JSON.parse(text); } catch (e) {} } }
  }
  Timer { id: poll; interval: 400; onTriggered: { status.running = true; appsProc.running = true; } }
  Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!status.running) status.running = true; if (!appsProc.running) appsProc.running = true; } }
  readonly property var muted: Settings.value("notifications.muted") ?? []
  // Muted apps stay listed even when no longer in history.
  readonly property var appList: [...new Set(apps.concat(muted))].sort()
  function shiftTime(t, d) {
    const p = String(t).split(":"); const m = (parseInt(p[0]) * 60 + parseInt(p[1]) + d + 1440) % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
  }

  Section { tag: "A"; name: "DO NOT DISTURB"; note: root.st.dnd ? "ON" : root.st.auto ? "AUTO · " + root.st.auto.toUpperCase() : "OFF" }
  SettingRow {
    label: "Do not disturb"
    hint: "Only critical notifications pop up. The rest go to history."
    value: root.st.dnd ? "ON BY HAND" : ""
    Toggle { checked: root.st.dnd; onToggled: (c) => root.ipc(["dnd", c ? "on" : "off"]) }
  }
  SettingRow {
    label: "When a window is fullscreen"
    Toggle { checked: Settings.value("notifications.auto.fullscreen"); onToggled: (c) => Settings.set("notifications.auto.fullscreen", c) }
  }
  SettingRow {
    label: "When the screen is shared"
    Toggle { checked: Settings.value("notifications.auto.sharing"); onToggled: (c) => Settings.set("notifications.auto.sharing", c) }
  }
  SettingRow {
    label: "When screens are mirrored"
    Toggle { checked: Settings.value("notifications.auto.mirror"); onToggled: (c) => Settings.set("notifications.auto.mirror", c) }
  }
  SettingRow {
    label: "On a schedule"
    value: Settings.value("notifications.schedule.on") ? Settings.value("notifications.schedule.from") + " – " + Settings.value("notifications.schedule.to") : "OFF"
    Toggle { checked: Settings.value("notifications.schedule.on"); onToggled: (c) => Settings.set("notifications.schedule.on", c) }
  }
  SettingRow {
    label: "From"
    dim: !Settings.value("notifications.schedule.on")
    Stepper { textWidth: 90; text: Settings.value("notifications.schedule.from"); onStep: (d) => Settings.set("notifications.schedule.from", root.shiftTime(Settings.value("notifications.schedule.from"), d * 30)) }
  }
  SettingRow {
    label: "To"
    dim: !Settings.value("notifications.schedule.on")
    Stepper { textWidth: 90; text: Settings.value("notifications.schedule.to"); onStep: (d) => Settings.set("notifications.schedule.to", root.shiftTime(Settings.value("notifications.schedule.to"), d * 30)) }
  }

  Section { tag: "B"; name: "HISTORY"; note: root.st.history + " KEPT · MEMORY ONLY" }
  SettingRow {
    label: "History size"
    hint: "Kept in memory, never on disk. Cleared when the shell restarts."
    Choice { options: [20, 50, 100].map((v) => ({ label: String(v), value: v })); current: Settings.value("notifications.history"); onPicked: (v) => Settings.set("notifications.history", v) }
  }
  SettingRow {
    label: "Clear history"
    ConfirmButton { label: "CLEAR"; onConfirmed: root.ipc(["clear"]) }
  }

  Section { tag: "C"; name: "APPS"; note: root.appList.length ? "POPUPS PER APP" : "NO NOTIFICATIONS YET" }
  Repeater {
    model: root.appList
    SettingRow {
      required property string modelData
      label: modelData
      value: root.muted.includes(modelData) ? "HISTORY ONLY" : "POPS UP"
      Toggle {
        checked: !root.muted.includes(modelData)
        onToggled: (c) => Settings.set("notifications.muted", c ? root.muted.filter((a) => a !== modelData) : root.muted.concat([modelData]))
      }
    }
  }
}
