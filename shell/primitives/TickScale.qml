import QtQuick
import Quickshell
import "../theme"

// Tick ruler that encodes a value 0..100.
// mode "fill": signal bar along the base (levels). mode "marker": signal line at the value (temperature, position).
Item {
  id: root
  property real value: 50
  property string mode: "fill"
  property int divisions: 40
  property bool accent: true           // colored; red signal unless tint is set
  property color tint: Theme.signal    // a data channel color (Theme.link, ...) for data levels
  // While dragging (Fader), draw the pointer's value at once, not animated
  // and not waiting for the service to echo it back.
  property bool live: false
  property real liveValue: 0
  readonly property real shown: live ? liveValue : value
  implicitWidth: 240
  implicitHeight: 18

  readonly property real step: width / divisions
  // Ticks sit on whole device pixels, so all are equally wide at 125 %. The
  // 0.03 keeps a scale that starts on half a pixel from rounding both ways.
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  Repeater {
    model: root.divisions + 1
    Rectangle {
      required property int index
      readonly property bool major: index % 10 === 0
      x: (Math.round(index * root.step * root.k) + 0.03) / root.k
      width: Math.max(1, Math.round(root.k)) / root.k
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
    color: root.accent ? root.tint : Theme.ink
    Behavior on width { enabled: !root.live; Ease { } }
  }
  Rectangle {
    visible: root.mode === "marker"
    x: root.width * Math.max(0, Math.min(100, root.shown)) / 100 - 1
    width: 2; height: root.height
    color: root.accent ? root.tint : Theme.ink
    Behavior on x { enabled: !root.live; Ease { } }
  }
}
