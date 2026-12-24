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
}
