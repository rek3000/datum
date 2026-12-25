import QtQuick
import QtQuick.Shapes
import "../theme"

// Callout line: from a point on a drawing to the label that names it.
// points: [[x, y], ...] in the parent's coordinates, drawn as a polyline with
// a dot on the first point (the thing pointed at).
Shape {
  id: root
  property var points: []
  property color color: Theme.ink
  property real dot: 3
  anchors.fill: parent
  preferredRendererType: Shape.CurveRenderer
  ShapePath {
    strokeColor: root.color
    strokeWidth: 1
    fillColor: "transparent"
    capStyle: ShapePath.FlatCap
    PathPolyline { path: root.points.map((p) => Qt.point(p[0], p[1])) }
  }
  Rectangle {
    visible: root.points.length > 0
    x: root.points.length ? root.points[0][0] - root.dot : 0
    y: root.points.length ? root.points[0][1] - root.dot : 0
    width: root.dot * 2; height: width; radius: root.dot
    color: root.color
  }
}
