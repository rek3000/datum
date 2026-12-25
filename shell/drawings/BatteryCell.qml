import QtQuick
import QtQuick.Shapes
import "../theme"
import "../primitives"

// Line drawing of the battery cell: an outlined body, a terminal nub and ten
// cells. Filled cells are charge (store color, signal when low). Empty cells
// are hatched, or striped when critical. Charging draws the plug and cable
// into the terminal. fillEdge is the x of the charge edge, for a leader.
Item {
  id: root
  property real level: 0            // 0..100
  property bool low: false
  property bool critical: false
  property bool charging: false
  readonly property int cells: 10
  readonly property int nub: 6
  readonly property int plug: charging ? 44 : 0
  readonly property real bodyW: width - nub - plug
  readonly property real cellW: (bodyW - 6 - (cells - 1) * 2) / cells
  readonly property int lit: Math.ceil(Math.max(0, Math.min(100, level)) / 10)
  readonly property real fillEdge: 3 + lit * (cellW + 2) - 2
  readonly property color charge: low ? Theme.signal : Theme.store
  implicitHeight: 40

  Rectangle {
    width: root.bodyW; height: root.height
    color: "transparent"; border.width: 1; border.color: Theme.ink; radius: 2
  }
  Rectangle {
    x: root.bodyW; y: root.height * 0.3
    width: root.nub; height: root.height * 0.4
    color: "transparent"; border.width: 1; border.color: Theme.ink
  }
  Repeater {
    model: root.cells
    Item {
      required property int index
      readonly property bool on: index < root.lit
      x: 3 + index * (root.cellW + 2); y: 3
      width: root.cellW; height: root.height - 6
      Rectangle { anchors.fill: parent; visible: parent.on; color: root.charge }
      Hatch { anchors.fill: parent; visible: !parent.on && !root.critical; gap: 4 }
      Stripes { anchors.fill: parent; visible: !parent.on && root.critical; band: 3 }
    }
  }
  // Plug and cable, only while charging.
  Shape {
    visible: root.charging
    x: root.bodyW + root.nub; width: root.plug; height: root.height
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      // prongs into the terminal, plug body, then the cable off to the right
      startX: 0; startY: root.height * 0.42
      PathLine { x: 6; y: root.height * 0.42 }
      PathMove { x: 0; y: root.height * 0.58 }
      PathLine { x: 6; y: root.height * 0.58 }
      PathMove { x: 6; y: root.height * 0.25 }
      PathLine { x: 18; y: root.height * 0.25 }
      PathLine { x: 18; y: root.height * 0.75 }
      PathLine { x: 6; y: root.height * 0.75 }
      PathLine { x: 6; y: root.height * 0.25 }
      PathMove { x: 18; y: root.height * 0.5 }
      PathCubic { x: root.plug; y: root.height; control1X: 32; control1Y: root.height * 0.5; control2X: 30; control2Y: root.height }
    }
  }
}
