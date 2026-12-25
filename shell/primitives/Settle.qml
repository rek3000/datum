import QtQuick
import "../theme"

// The settle tick (whole item). Numbers use Digits, which moves only the
// changed characters. When a number changes, it slides in from the side it moved
// toward (up when it rises, down when it falls) and lands. Used on every live
// readout so a change is felt without a second indicator.
//   Text { text: v; transform: Settle { value: v } }
// Values that are not numbers (MUTE, --) do not move.
Translate {
  id: t
  property var value
  property real distance: 4
  property real last: NaN
  onValueChanged: {
    const v = Number(value);
    if (!isNaN(last) && !isNaN(v) && v !== last && Theme.speed > 0) {
      anim.from = v > last ? t.distance : -t.distance;
      anim.restart();
    }
    last = v;
  }
  property NumberAnimation anim: NumberAnimation {
    target: t; property: "y"; to: 0
    duration: Theme.durDefault
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.curveEmphasized
  }
}
