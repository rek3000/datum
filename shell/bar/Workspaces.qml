import QtQuick
import "../theme"
import "../primitives"
import "../services"

// This screen's occupied workspaces plus the shown one, as blocks: wide
// cells in the top strip, big square blocks stacked in the left column.
Grid {
  id: root
  property var screen: null
  property bool vertical: false
  property bool tips: true
  columns: vertical ? 1 : 99
  spacing: vertical ? 4 : 3
  Repeater {
    model: Compositor.workspacesOn(root.screen)
    Cell {
      required property var modelData
      implicitWidth: root.vertical ? 40 : 34
      implicitHeight: root.vertical ? 40 : 26
      textSize: root.vertical ? Theme.sizeRow : Theme.sizeHint
      text: root.vertical ? String(modelData.label) : String(modelData.label).padStart(2, "0")
      kind: modelData.active ? "active" : modelData.urgent ? "outline" : "occupied"
      line: kind === "occupied" ? Theme.hairline : kind === "outline" ? Theme.focusRing : 0
      stroke: kind === "occupied" ? Theme.inkFaint : Theme.ink
      tipBar: true; tip: root.tips ? Compositor.appsOn(modelData.id) : ""
      onClicked: Compositor.focusWorkspace(modelData.id)
      onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
    }
  }
}
