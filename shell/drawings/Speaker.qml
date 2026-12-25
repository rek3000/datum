import QtQuick
import QtQuick.Shapes
import "../theme"

// Line drawing of a speaker: the driver box and cone, with up to three sound
// arcs for the level (link color). Muted draws a cross instead of arcs.
Item {
  id: root
  property int level: 0              // 0..100
  property bool muted: false
  readonly property int arcs: muted ? 0 : level <= 0 ? 0 : level < 34 ? 1 : level < 67 ? 2 : 3
  implicitWidth: 64; implicitHeight: 44
  readonly property real cy: height / 2

  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      startX: 2; startY: root.cy - 7
      PathLine { x: 10; y: root.cy - 7 } PathLine { x: 22; y: root.cy - 17 }
      PathLine { x: 22; y: root.cy + 17 } PathLine { x: 10; y: root.cy + 7 }
      PathLine { x: 2; y: root.cy + 7 } PathLine { x: 2; y: root.cy - 7 }
      PathMove { x: 10; y: root.cy - 7 } PathLine { x: 10; y: root.cy + 7 }
    }
    ShapePath {
      strokeColor: root.muted ? Theme.inkMuted : Theme.link; strokeWidth: 1; fillColor: "transparent"
      PathAngleArc { centerX: 22; centerY: root.cy; radiusX: root.arcs >= 1 ? 9 : 0; radiusY: radiusX; startAngle: -45; sweepAngle: 90 }
      PathMove { x: 22 + (root.arcs >= 2 ? 17 : 0) * 0.707; y: root.cy - (root.arcs >= 2 ? 17 : 0) * 0.707 }
      PathAngleArc { centerX: 22; centerY: root.cy; radiusX: root.arcs >= 2 ? 17 : 0; radiusY: radiusX; startAngle: -45; sweepAngle: 90 }
      PathMove { x: 22 + (root.arcs >= 3 ? 25 : 0) * 0.707; y: root.cy - (root.arcs >= 3 ? 25 : 0) * 0.707 }
      PathAngleArc { centerX: 22; centerY: root.cy; radiusX: root.arcs >= 3 ? 25 : 0; radiusY: radiusX; startAngle: -45; sweepAngle: 90 }
      // muted: a cross
      PathMove { x: root.muted ? 32 : 22; y: root.muted ? root.cy - 7 : root.cy }
      PathLine { x: root.muted ? 46 : 22; y: root.muted ? root.cy + 7 : root.cy }
      PathMove { x: root.muted ? 46 : 22; y: root.muted ? root.cy - 7 : root.cy }
      PathLine { x: root.muted ? 32 : 22; y: root.muted ? root.cy + 7 : root.cy }
    }
  }
}
