import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Software dimming for a screen whose monitor ignores DDC/CI writes: a
// black, click-through layer above everything. Brightness 100 = no layer.
PanelWindow {
  id: root
  required property var modelData
  screen: modelData
  readonly property int level: Brightness.soft[modelData.name] ?? 100
  visible: level < 100
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "datum-dim"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}                       // clicks pass through
  color: Qt.rgba(0, 0, 0, (100 - level) / 100 * 0.9)
}
