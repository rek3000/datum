import QtQuick
import Quickshell
import "../theme"
import "../services"

// One bar per screen, on the top layer, reserving its space: a strip along
// the top, or a column on the left (Theme.barLeft).
PanelWindow {
  required property var modelData
  screen: modelData
  anchors { top: true; left: true; right: !Theme.barLeft; bottom: Theme.barLeft }
  implicitHeight: Theme.barHeight
  implicitWidth: Theme.barWidth
  color: "transparent"
  // Tray (and the panel IPC) only on the primary screen.
  BarContent { anchors.fill: parent; screen: modelData; showTray: Screens.isPrimary(modelData) }
}
