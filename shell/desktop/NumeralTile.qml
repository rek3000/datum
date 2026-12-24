import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 005 WORKSPACE: the active workspace as a solid numeral in a stamp tile.
// The side line lists the workspaces in use. Cross-fades on switch.
Tile {
  id: root
  property int ws: 1
  index: "005"; title: "Workspace"
  meta: Compositor.workspaces.length + " in use"
  pad: 0
  property int shownA: ws
  property int shownB: ws
  property bool onA: true
  onWsChanged: { if (onA) shownB = ws; else shownA = ws; onA = !onA; }
  Item {
    id: area
    width: parent.width; height: root.height - root.headHeight - 2
    clip: true
    component Num: Text {
      color: Theme.ink
      font.family: Theme.display; font.weight: Font.Medium
      readonly property real px: Math.min(area.height * 0.72, area.width * 0.78)
      font.pixelSize: px
      font.letterSpacing: -px * 0.06
      font.features: { "tnum": 1 }
      x: -px * 0.03
      y: area.height - height * 0.86
      renderType: Text.QtRendering
      Behavior on opacity { NumberAnimation { duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }
    }
    Num { text: String(root.shownA).padStart(2, "0"); opacity: root.onA ? 1 : 0 }
    Num { text: String(root.shownB).padStart(2, "0"); opacity: root.onA ? 0 : 1 }
    Label {
      // reads top to bottom along the right edge
      rotation: 90; transformOrigin: Item.TopLeft
      x: area.width - 14; y: 14
      text: Compositor.workspaces.map((w) => String(w.id).padStart(2, "0")).join(" · ")
      tone: "muted"; size: Theme.sizeCaption
    }
  }
}
