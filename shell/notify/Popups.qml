import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Notification stack, top right of the given screen, under the bar.
PanelWindow {
  required property var screenRef
  screen: screenRef
  anchors { top: true; right: true }
  margins { top: Theme.barTop + Theme.gapS; right: Theme.gapS }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "datum-notifications"
  visible: Notifs.list.values.length > 0
  implicitWidth: 353     // as wide as the calendar panel, which covers it
  implicitHeight: Math.max(1, stack.implicitHeight + 1)     // spare column and row, see Panel.qml
  color: "transparent"

  Column {
    id: stack
    spacing: Theme.gapS
    Repeater { model: Notifs.list; Ticket {} }
  }
}
