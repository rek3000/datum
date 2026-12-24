import QtQuick
import "../primitives"
import "../services"

// Numbered cells: occupied workspaces plus the active one.
Row {
  spacing: 2
  Repeater {
    model: Compositor.workspaces
    Cell {
      required property var modelData
      text: String(modelData.id).padStart(2, "0")
      kind: modelData.active ? "active" : modelData.urgent ? "outline" : "occupied"
      onClicked: Compositor.focusWorkspace(modelData.id)
      onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
    }
  }
}
