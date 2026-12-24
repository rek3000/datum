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
  BarContent { anchors.fill: parent }
}
