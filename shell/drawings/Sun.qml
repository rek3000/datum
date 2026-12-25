import QtQuick
import QtQuick.Shapes
import "../theme"

// Line drawing of the sun: a disc with twelve rays whose length follows the
// level. With the night filter on, a crescent replaces the disc.
Item {
  id: root
  property int level: 0              // 0..100
  property bool night: false
  implicitWidth: 48; implicitHeight: 48
  readonly property real c: width / 2
  readonly property real r0: width * 0.2
  readonly property real r1: r0 + 4 + (width / 2 - r0 - 5) * Math.max(0, Math.min(100, level)) / 100

  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      PathAngleArc { centerX: root.c; centerY: root.c; radiusX: root.r0; radiusY: root.r0; startAngle: 0; sweepAngle: 360 }
    }
    ShapePath {
      strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
      PathMultiline {
        paths: [...Array(12).keys()].map((i) => {
          const a = i * Math.PI / 6;
          return [Qt.point(root.c + Math.cos(a) * (root.r0 + 3), root.c + Math.sin(a) * (root.r0 + 3)),
                  Qt.point(root.c + Math.cos(a) * root.r1, root.c + Math.sin(a) * root.r1)];
        })
      }
    }
  }
  // crescent cut: a paper disc over the right side
  Rectangle {
    visible: root.night
    x: root.c - root.r0 * 0.2; y: root.c - root.r0 * 1.1
    width: root.r0 * 1.8; height: width; radius: width / 2
    color: Theme.paperRaised; border.width: 1; border.color: Theme.ink
  }
}
