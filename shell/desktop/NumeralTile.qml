import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 003 WORKSPACE: the active workspace as a solid numeral. Cross-fades on
// switch. The bar lists the other workspaces.
Tile {
  id: root
  property int ws: 1
  index: "003"; title: "Workspace"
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
  }
}
