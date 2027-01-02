pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Io
import Quickshell.Services.UPower
import "notif-rules.js" as Rules

// Notification server (org.freedesktop.Notifications). Only one owner per
// session: plasmashell in Plasma, this shell in Hyprland.
// Keeps a short history (memory only, newest first) and a do-not-disturb
// switch. With do not disturb on, only critical notifications pop up; the
// rest go straight to history.
Singleton {
  id: root
  readonly property var list: server.trackedNotifications
  property bool dnd: false            // the user's switch
  // Automatic do not disturb, as in Plasma (all three on by default there):
  // a fullscreen window is focused, the screen is shared, or screens mirror.
  // Each rule can be turned off in Settings > Notifications, and a daily
  // schedule can turn do not disturb on (settings.json notifications.*).
  readonly property string autoReason: Rules.reason({
    focus: Quiet.focusMode, schedule: inSchedule,
    sharing: Compositor.screencasting, autoSharing: Settings.value("notifications.auto.sharing"),
    mirrored: Compositor.mirrored, autoMirror: Settings.value("notifications.auto.mirror"),
    fullscreen: Compositor.fullscreenFocused, autoFullscreen: Settings.value("notifications.auto.fullscreen"),
  })
  readonly property bool inSchedule: !!Settings.value("notifications.schedule.on")
    && Rules.inSchedule(Time.now, Settings.value("notifications.schedule.from"), Settings.value("notifications.schedule.to"))
  readonly property bool quiet: dnd || autoReason !== ""
  // The day's log, newest first: notifications plus system events (power,
  // network, profile, do not disturb). Each entry has a running number for
  // the session, shown as 001, 002... on tickets and in the calendar panel.
  property var history: []           // [{ no, app, desktop, summary, body, time, critical, system }]
  property int seq: 0
  // System events go to the log only; they never pop up. The first seconds
  // after start are skipped, so initial values are not logged as changes.
  property bool started: false
  Timer { interval: 4000; running: true; onTriggered: root.started = true }
  function record(app, summary) {
    if (!started) return;
    root.seq += 1;
    root.history = Rules.push(root.history, { no: root.seq, app, summary, body: "", time: new Date(), critical: false, system: true }, root.historyMax);
  }
  onDndChanged: record("System", dnd ? "Do not disturb on" : "Do not disturb off")
  Connections {
    target: Power
    function onDischargingChanged() { if (Power.present) root.record("Power", Power.discharging ? "On battery" : "Plugged in"); }
  }
  Connections {
    target: PowerProfiles
    function onProfileChanged() {
      const p = PowerProfiles.profile;
      root.record("Power", "Profile " + (p === PowerProfile.PowerSaver ? "Saver" : p === PowerProfile.Performance ? "Performance" : "Balanced"));
    }
  }
  Connections {
    target: Network
    function onSummaryChanged() { root.record("Network", Network.summary === "OFF" || Network.summary === "" ? "Offline" : "Connected · " + Network.summary); }
  }
  readonly property int historyMax: Settings.value("notifications.history")
  readonly property var muted: Settings.value("notifications.muted") ?? []
  onHistoryMaxChanged: if (history.length > historyMax) history = history.slice(0, historyMax)

  function clearHistory() { history = []; }

  // `qs -c datum ipc call notifs status|dnd on|off|toggle`
  IpcHandler {
    target: "notifs"
    function status(): string { return JSON.stringify({ dnd: root.dnd, auto: root.autoReason, quiet: root.quiet, history: root.history.length }); }
    function dnd(state: string): void { root.dnd = state === "toggle" ? !root.dnd : state === "on"; }
    function clear(): void { root.clearHistory(); }
    // App names seen in history, for Settings > Notifications.
    function apps(): string { return JSON.stringify(Rules.appsOf(root.history)); }
    // The log as text, newest first: "014 22:41 Power  On battery".
    function log(): string { return Rules.logText(root.history, (t) => Qt.formatTime(t, "HH:mm")); }
  }

  NotificationServer {
    id: server
    keepOnReload: true
    actionsSupported: true
    bodySupported: true
    onNotification: (n) => {
      const critical = n.urgency === NotificationUrgency.Critical;
      // A temporary one pops up, but does not go in the log.
      if (!n.transient) {
        const no = root.seq += 1;
        root.history = Rules.push(root.history, { no, app: n.appName || "Notification", desktop: n.desktopEntry || "", summary: n.summary || "",
                          body: n.body || "", time: new Date(), critical, system: false }, root.historyMax);
        // An app can change its notification later (a download, a chat).
        const update = () => root.history = root.history.map((h) => h.no === no ? Object.assign({}, h, { summary: n.summary || "", body: n.body || "", time: new Date() }) : h);
        n.summaryChanged.connect(update); n.bodyChanged.connect(update);
      }
      // Untracked notifications are closed at once, so they never pop up.
      if (critical) Sounds.play("error");
      n.tracked = critical || (!root.quiet && !root.muted.includes(n.appName || "Notification"));
    }
  }
}
