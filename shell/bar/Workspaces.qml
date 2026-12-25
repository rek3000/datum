import QtQuick
import "../primitives"
import "../services"

// Numbered cells: this screen's occupied workspaces plus the shown one.
Row {
  property var screen: null
  spacing: 2
  Repeater {
    model: Compositor.workspacesOn(parent.screen)
    Cell {
      required property var modelData
      text: String(modelData.label).padStart(2, "0")
      kind: modelData.active ? "active" : modelData.urgent ? "outline" : "occupied"
      onClicked: Compositor.focusWorkspace(modelData.id)
      onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
    }
  }
}
