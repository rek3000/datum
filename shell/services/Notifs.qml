pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server (org.freedesktop.Notifications). Only one owner per
// session: plasmashell in Plasma, this shell in Hyprland.
Singleton {
  readonly property var list: server.trackedNotifications

  NotificationServer {
    id: server
    keepOnReload: true
    actionsSupported: true
    bodySupported: true
    onNotification: (n) => { n.tracked = true; }
  }
}
