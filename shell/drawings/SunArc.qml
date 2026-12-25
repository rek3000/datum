import QtQuick
import QtQuick.Shapes
import "../theme"
import "../primitives"

// The day as a drawing: a horizon line, the sun's path as an arc from
// sunrise to sunset, and the sun where it is now. Below the horizon (night)
// the sun sits hatched on the line. Times label the two ends.
Item {
  id: root
  property int rise: -1              // minutes after midnight
  property int set: -1
  property int now: 0
  property string riseText: ""
  property string setText: ""
  implicitHeight: 64
  readonly property real baseY: height - 18
  readonly property real arcH: baseY - 6
  readonly property real t: set > rise ? (now - rise) / (set - rise) : -1
  readonly property bool day: t >= 0 && t <= 1
  readonly property real sx: day ? width * t : (now < rise ? 0 : width)
  readonly property real sy: day ? baseY - arcH * Math.sin(Math.PI * t) : baseY

  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      startX: 0; startY: root.baseY
      PathLine { x: root.width; y: root.baseY }
    }
    ShapePath {
      strokeColor: Theme.inkMuted; strokeWidth: 1; fillColor: "transparent"
      strokeStyle: ShapePath.DashLine; dashPattern: [2, 3]
      startX: 0; startY: root.baseY
      PathQuad { x: root.width; y: root.baseY; controlX: root.width / 2; controlY: root.baseY - root.arcH * 2 }
    }
  }
  // The sun's position is drawn on a true sine path; the dashed guide is a
  // quadratic of the same height, close enough to read as one curve.
  Rectangle {
    x: root.sx - 6; y: root.sy - 6; width: 12; height: 12; radius: 6
    color: root.day ? Theme.ink : Theme.paper
    border.width: 1; border.color: Theme.ink
  }
  Label { y: root.baseY + 5; text: root.riseText; tone: "muted"; size: Theme.sizeCaption }
  Label { anchors.right: parent.right; y: root.baseY + 5; text: root.setText; tone: "muted"; size: Theme.sizeCaption }
}
