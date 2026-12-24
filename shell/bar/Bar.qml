import QtQuick
import Quickshell
import "../theme"

// One bar per screen, on the top layer, reserving its height.
PanelWindow {
  required property var modelData
  screen: modelData
  anchors { top: true; left: true; right: true }
  implicitHeight: Theme.barHeight
  color: "transparent"
  // Tray only on the primary screen (first in the list = HDMI-A-1 when present).
  BarContent { anchors.fill: parent; showTray: modelData === Quickshell.screens.find((s) => s.name === "HDMI-A-1") || modelData === Quickshell.screens[0] }
}
