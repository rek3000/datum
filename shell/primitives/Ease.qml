import QtQuick
import "../theme"

// The one DATUM motion: 220 ms on the emphasized curve (fast out, soft land).
// Use it for every property animation, so all surfaces move alike.
// Closing motions set duration: Theme.durClose.
NumberAnimation {
  duration: Theme.durDefault
  easing.type: Easing.BezierSpline
  easing.bezierCurve: Theme.curveEmphasized
}
