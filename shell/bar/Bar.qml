import QtQuick
import Quickshell
import "../theme"
import "../services"

// One bar per screen, on the top layer, reserving its height.
PanelWindow {
  required property var modelData
  screen: modelData
  anchors { top: true; left: true; right: true }
  implicitHeight: Theme.barHeight
  color: "transparent"
  // Tray (and the panel IPC) only on the primary screen.
  BarContent { anchors.fill: parent; screen: modelData; showTray: Screens.isPrimary(modelData) }
}
