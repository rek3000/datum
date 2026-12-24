import QtQuick
import "../theme"

// Tick ruler that encodes a value 0..100.
// mode "fill": signal bar along the base (levels). mode "marker": signal line at the value (temperature, position).
Item {
  id: root
  property real value: 50
  property string mode: "fill"
  property int divisions: 40
  property bool accent: true           // red signal; one red per surface
  // While dragging (Fader), draw the pointer's value at once, not animated
  // and not waiting for the service to echo it back.
  property bool live: false
  property real liveValue: 0
  readonly property real shown: live ? liveValue : value
  implicitWidth: 240
  implicitHeight: 18

  readonly property real step: width / divisions
  Repeater {
    model: root.divisions + 1
    Rectangle {
      required property int index
      readonly property bool major: index % 10 === 0
      x: Math.round(index * root.step)
      width: 1
      height: major ? 14 : index % 5 === 0 ? 9 : 5
      anchors.bottom: parent.bottom
      color: Theme.ink
      opacity: major ? 1 : 0.55
    }
  }
  Rectangle {
    visible: root.mode === "fill"
    anchors.bottom: parent.bottom
    height: 3
    width: root.width * Math.max(0, Math.min(100, root.shown)) / 100
    color: root.accent ? Theme.signal : Theme.ink
    Behavior on width { enabled: !root.live; NumberAnimation { duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }
  }
  Rectangle {
    visible: root.mode === "marker"
    x: root.width * Math.max(0, Math.min(100, root.shown)) / 100 - 1
    width: 2; height: root.height
    color: root.accent ? Theme.signal : Theme.ink
    Behavior on x { enabled: !root.live; NumberAnimation { duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }
  }
}
