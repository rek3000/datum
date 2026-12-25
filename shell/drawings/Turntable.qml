import QtQuick
import QtQuick.Shapes
import "../theme"
import "../primitives"

// Line drawing of a turntable seen from above. The record turns while the
// player plays (33 rpm, slowed to one turn per 4 s so it reads as motion,
// not flicker). The tonearm tracks the position: it sits on the outer groove
// at the start and moves in toward the label as the track runs.
Item {
  id: root
  property real progress: 0          // 0..1 through the track
  property bool playing: false
  property bool live: true
  implicitWidth: 150; implicitHeight: 120

  readonly property real rr: Math.min(height - 16, width - 46) / 2   // record radius
  readonly property real cx: 8 + rr
  readonly property real cy: height / 2

  // plinth
  Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.ink; radius: 2 }

  Item {
    id: disc
    x: root.cx - root.rr; y: root.cy - root.rr
    width: root.rr * 2; height: width
    RotationAnimation on rotation {
      running: root.playing && root.live; loops: Animation.Infinite
      from: 0; to: 360; duration: 4000
    }
    Shape {
      anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
        PathAngleArc { centerX: root.rr; centerY: root.rr; radiusX: root.rr; radiusY: root.rr; startAngle: 0; sweepAngle: 360 }
      }
      // grooves
      ShapePath {
        strokeColor: Theme.inkMuted; strokeWidth: 1; fillColor: "transparent"
        PathAngleArc { centerX: root.rr; centerY: root.rr; radiusX: root.rr * 0.82; radiusY: root.rr * 0.82; startAngle: 20; sweepAngle: 300 }
        PathMove { x: root.rr + root.rr * 0.66; y: root.rr }
        PathAngleArc { centerX: root.rr; centerY: root.rr; radiusX: root.rr * 0.66; radiusY: root.rr * 0.66; startAngle: 200; sweepAngle: 280 }
      }
      // label, with a mark so the turn shows
      ShapePath {
        strokeColor: Theme.link; strokeWidth: 1; fillColor: "transparent"
        PathAngleArc { centerX: root.rr; centerY: root.rr; radiusX: root.rr * 0.34; radiusY: root.rr * 0.34; startAngle: 0; sweepAngle: 360 }
        PathMove { x: root.rr; y: root.rr - root.rr * 0.34 }
        PathLine { x: root.rr; y: root.rr - root.rr * 0.14 }
      }
    }
    Rectangle { x: root.rr - 2; y: root.rr - 2; width: 4; height: 4; radius: 2; color: Theme.ink }
  }

  // Tonearm: pivot top right; the stylus lands between the outer groove
  // (progress 0) and the label edge (progress 1).
  readonly property real px: width - 18
  readonly property real py: 16
  readonly property real reach: rr * (0.9 - 0.52 * Math.max(0, Math.min(1, progress)))
  // stylus on the record at angle -20 degrees from the right
  readonly property real sx: cx + reach * Math.cos(-0.35)
  readonly property real sy: cy - reach * Math.sin(-0.35)
  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      PathAngleArc { centerX: root.px; centerY: root.py; radiusX: 6; radiusY: 6; startAngle: 0; sweepAngle: 360 }
      PathMove { x: root.px; y: root.py + 6 }
      PathLine { x: root.px; y: root.height - 30 }
      PathLine { x: root.sx; y: root.sy }
    }
    ShapePath {
      strokeColor: Theme.link; strokeWidth: 2; fillColor: "transparent"
      startX: root.sx - 3; startY: root.sy - 3
      PathLine { x: root.sx + 3; y: root.sy + 3 }
    }
  }
  Behavior on progress { Ease { } }
}
