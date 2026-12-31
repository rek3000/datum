import QtQuick
import "../theme"
import "../primitives"
import "../services"

// This screen's workspaces 1 to 9: cells in the top strip, blocks stacked in
// the left column. A short line under the number marks a workspace
// that has windows. An empty one has a muted number.
Grid {
  id: root
  property var screen: null
  property bool vertical: false
  property bool tips: true
  readonly property var list: Compositor.workspacesOn(screen)
  columns: vertical ? 1 : 99
  spacing: 2
  Repeater {
    model: root.list.length             // a count: the cells stay when a window opens
    Cell {
      id: cell
      required property int index
      readonly property var ws: root.list[index] ?? ({ id: 0, label: "", active: false, urgent: false, windows: false })
      implicitWidth: root.vertical ? 40 : 30
      implicitHeight: root.vertical ? 30 : 26
      textSize: root.vertical ? Theme.sizeRow : Theme.sizeHint
      text: root.vertical ? String(ws.label) : String(ws.label).padStart(2, "0")
      kind: ws.active ? "active" : ws.urgent ? "outline" : ws.windows ? "occupied" : "empty"
      line: kind === "outline" ? Theme.focusRing : 0
      tipBar: true; tip: root.tips && ws.windows ? Compositor.appsOn(ws.id) : ""
      onClicked: Compositor.focusWorkspace(ws.id)
      onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
      Rectangle {
        parent: cell; visible: !!cell.ws.windows
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        width: 14; height: 2; color: cell.textColor
      }
    }
  }
}
