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
  readonly property var halfHours: Array.from({ length: 48 }, (_, i) => String(Math.floor(i / 2)).padStart(2, "0") + (i % 2 ? ":30" : ":00"))
  function shiftTime(t, d) {
    const p = String(t).split(":"); const m = (parseInt(p[0]) * 60 + parseInt(p[1]) + d + 1440) % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
  }

  Section { name: "DO NOT DISTURB" }
  SettingRow {
    label: "Do not disturb"
    hint: "Only critical notifications pop up. The rest go to history."
    Toggle { checked: root.st.dnd; onToggled: (c) => { root.ipc(["dnd", c ? "on" : "off"]); Status.show("Do not disturb · " + (c ? "on" : "off"), () => root.ipc(["dnd", c ? "off" : "on"])); } }
  }
  Section { name: "TURNS ON BY ITSELF"; note: root.st.auto ? "ON NOW · " + root.st.auto.toUpperCase() : "" }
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
    Toggle { checked: Settings.value("notifications.schedule.on"); onToggled: (c) => Settings.set("notifications.schedule.on", c) }
  }
  SettingRow {
    label: "From"
    dim: !Settings.value("notifications.schedule.on")
    Stepper { textWidth: 110; text: Settings.value("notifications.schedule.from"); options: root.halfHours; index: root.halfHours.indexOf(text)
      onStep: (d) => Settings.set("notifications.schedule.from", root.shiftTime(Settings.value("notifications.schedule.from"), d * 30))
      onPicked: (i) => Settings.set("notifications.schedule.from", root.halfHours[i]) }
  }
  SettingRow {
    label: "To"
    dim: !Settings.value("notifications.schedule.on")
    Stepper { textWidth: 110; text: Settings.value("notifications.schedule.to"); options: root.halfHours; index: root.halfHours.indexOf(text)
      onStep: (d) => Settings.set("notifications.schedule.to", root.shiftTime(Settings.value("notifications.schedule.to"), d * 30))
      onPicked: (i) => Settings.set("notifications.schedule.to", root.halfHours[i]) }
  }

  Section { name: "HISTORY"; note: root.st.history + " KEPT · MEMORY ONLY" }
  SettingRow {
    label: "History size"
    hint: "Kept in memory, never on disk. Cleared when the shell restarts."
    Choice { options: [20, 50, 100].map((v) => ({ label: String(v), value: v })); current: Settings.value("notifications.history"); onPicked: (v) => Settings.set("notifications.history", v) }
  }
  SettingRow {
    label: "Clear history"
    ConfirmButton { label: "CLEAR"; onConfirmed: { root.ipc(["clear"]); Status.show("History cleared"); } }
  }

  Section { name: "POPUPS PER APP"; note: root.appList.length ? "" : "NO NOTIFICATIONS YET" }
  Repeater {
    model: root.appList
    SettingRow {
      required property string modelData
      label: modelData
      hint: root.muted.includes(modelData) ? "Goes straight to history." : ""
      Toggle {
        checked: !root.muted.includes(modelData)
        onToggled: (c) => Settings.set("notifications.muted", c ? root.muted.filter((a) => a !== modelData) : root.muted.concat([modelData]))
      }
    }
  }
}
