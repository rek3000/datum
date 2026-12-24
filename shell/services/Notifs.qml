pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server (org.freedesktop.Notifications). Only one owner per
// session: plasmashell in Plasma, this shell in Hyprland.
// Keeps a short history (memory only, newest first) and a do-not-disturb
// switch. With do not disturb on, only critical notifications pop up; the
// rest go straight to history.
Singleton {
  id: root
  readonly property var list: server.trackedNotifications
  property bool dnd: false
  property var history: []           // [{ app, summary, body, time, critical }]
  readonly property int historyMax: 50

  function clearHistory() { history = []; }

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
      n.tracked = critical || !root.dnd;
    }
  }
}
