pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Io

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
  readonly property string autoReason: Compositor.screencasting && Settings.value("notifications.auto.sharing") ? "Screen sharing"
                                     : Compositor.mirrored && Settings.value("notifications.auto.mirror") ? "Screens mirrored"
                                     : Compositor.fullscreenFocused && Settings.value("notifications.auto.fullscreen") ? "Fullscreen"
                                     : inSchedule ? "Schedule" : ""
  readonly property bool inSchedule: {
    if (!Settings.value("notifications.schedule.on")) return false;
    const n = Time.now, m = n.getHours() * 60 + n.getMinutes();
    const t = (s) => { const p = String(s).split(":"); return parseInt(p[0]) * 60 + parseInt(p[1] || 0); };
    const f = t(Settings.value("notifications.schedule.from")), e = t(Settings.value("notifications.schedule.to"));
    return f <= e ? (m >= f && m < e) : (m >= f || m < e);
  }
  readonly property bool quiet: dnd || autoReason !== ""
  property var history: []           // [{ app, summary, body, time, critical }]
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
    function apps(): string { return JSON.stringify([...new Set(root.history.map((h) => h.app))]); }
  }

  NotificationServer {
    id: server
    keepOnReload: true
    actionsSupported: true
    bodySupported: true
    onNotification: (n) => {
      const critical = n.urgency === NotificationUrgency.Critical;
      root.history = [{ app: n.appName || "Notification", summary: n.summary || "", body: n.body || "",
                        time: new Date(), critical }].concat(root.history).slice(0, root.historyMax);
      // Untracked notifications are closed at once, so they never pop up.
      n.tracked = critical || (!root.quiet && !root.muted.includes(n.appName || "Notification"));
    }
  }
}
