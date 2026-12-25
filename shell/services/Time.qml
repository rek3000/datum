pragma Singleton
import QtQuick
import Quickshell

// Formatted clock strings for the bar, widgets and lock screen.
Singleton {
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property date now: clock.date
  // Settings > Time and place: 24 or 12 hour clock, date order.
  readonly property bool h12: Settings.value("time.clock") === "12"
  // Qt's "h" stays 0..23 unless the format has AP, so 12 hour is built here.
  readonly property string time: h12 ? ((now.getHours() + 11) % 12 + 1) + ":" + String(now.getMinutes()).padStart(2, "0") : Qt.formatDateTime(now, "HH:mm")
  readonly property string ampm: h12 ? (now.getHours() < 12 ? "AM" : "PM") : ""
  readonly property string day: Qt.formatDateTime(now, "ddd").toUpperCase()
  readonly property string date: Qt.formatDateTime(now, Settings.value("time.date") || "dd.MM.yy")
  // Week start: 1 Monday (ISO), 0 Sunday.
  readonly property int weekStart: Settings.value("time.weekStart") === "sunday" ? 0 : 1
  readonly property bool weekNumbers: Settings.value("time.weekNumbers")
  // "UTC+07" style offset of the local zone.
  readonly property int week: {     // ISO 8601 week number
    const t = new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()));
    t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
    return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
  }
  readonly property string tz: {
    const m = -now.getTimezoneOffset(), h = Math.floor(Math.abs(m) / 60), r = Math.abs(m) % 60;
    return "UTC" + (m < 0 ? "-" : "+") + String(h).padStart(2, "0") + (r ? ":" + String(r).padStart(2, "0") : "");
  }
}
