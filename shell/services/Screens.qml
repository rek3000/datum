pragma Singleton
import QtQuick
import Quickshell

// The primary screen carries the tray, widgets, notifications and the lock
// password row. HDMI-A-1 when connected, else the first screen (laptop alone).
// Choose it in Settings > Displays (settings.json displays.primary), or
// override with DATUM_PRIMARY=<output name>.
Singleton {
  readonly property string preferred: Quickshell.env("DATUM_PRIMARY") || Settings.value("displays.primary") || "HDMI-A-1"
  readonly property var primary: Quickshell.screens.find((s) => s.name === preferred) ?? Quickshell.screens[0] ?? null
  function isPrimary(screen) { return screen !== null && screen === primary; }
}
