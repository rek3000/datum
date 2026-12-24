pragma Singleton
import QtQuick
import Quickshell

// Formatted clock strings for the bar, widgets and lock screen.
Singleton {
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property date now: clock.date
  readonly property string time: Qt.formatDateTime(now, "HH:mm")
  readonly property string day: Qt.formatDateTime(now, "ddd").toUpperCase()
  readonly property string date: Qt.formatDateTime(now, "dd.MM.yy")
  // "UTC+07" style offset of the local zone.
  readonly property string tz: {
    const m = -now.getTimezoneOffset(), h = Math.floor(Math.abs(m) / 60), r = Math.abs(m) % 60;
    return "UTC" + (m < 0 ? "-" : "+") + String(h).padStart(2, "0") + (r ? ":" + String(r).padStart(2, "0") : "");
  }
}
