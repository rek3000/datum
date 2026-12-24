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
  readonly property string autoReason: Compositor.screencasting ? "Screen sharing"
                                     : Compositor.mirrored ? "Screens mirrored"
                                     : Compositor.fullscreenFocused ? "Fullscreen" : ""
  readonly property bool quiet: dnd || autoReason !== ""
  property var history: []           // [{ app, summary, body, time, critical }]
  readonly property int historyMax: 50

  function clearHistory() { history = []; }

  // `qs -c datum ipc call notifs status|dnd on|off|toggle`
  IpcHandler {
    target: "notifs"
    function status(): string { return JSON.stringify({ dnd: root.dnd, auto: root.autoReason, quiet: root.quiet, history: root.history.length }); }
    function dnd(state: string): void { root.dnd = state === "toggle" ? !root.dnd : state === "on"; }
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
      n.tracked = critical || !root.quiet;
    }
  }
}
