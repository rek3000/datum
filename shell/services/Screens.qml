pragma Singleton
import QtQuick
import Quickshell

// The primary screen carries the tray, widgets, notifications and the lock
// password row. The first external screen, else the laptop panel.
// Choose it in Settings > Displays (settings.json displays.primary), or
// override with DATUM_PRIMARY=<output name>.
Singleton {
  readonly property string preferred: Quickshell.env("DATUM_PRIMARY") || Settings.value("displays.primary")
  readonly property var primary: Quickshell.screens.find((s) => s.name === preferred)
    ?? Quickshell.screens.find((s) => !s.name.startsWith("eDP")) ?? Quickshell.screens[0] ?? null
  function isPrimary(screen) { return screen !== null && screen === primary; }
}
