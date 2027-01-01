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
  property real mark: -1               // a limit on the scale, 0..100: a full-height ink line
  // While dragging (Fader), draw the pointer's value at once, not animated
  // and not waiting for the service to echo it back.
  property bool live: false
  property real liveValue: 0
  readonly property real shown: live ? liveValue : value
  implicitWidth: 240
  implicitHeight: 18

  readonly property real step: width / divisions
  // Ticks sit on whole device pixels, so the steps between them are even. The
  // 0.03 keeps a scale that starts on half a pixel from rounding both ways.
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  Repeater {
    model: root.divisions + 1
    Rule {
      required property int index
      readonly property bool major: index % 10 === 0
      x: (Math.round(index * root.step * root.k) + 0.03) / root.k
      vertical: true
      height: major ? 14 : index % 5 === 0 ? 9 : 5
      anchors.bottom: parent.bottom
      opacity: major ? 0.999 : 0.55
    }
  }
  Rectangle {
    visible: root.mark >= 0
    anchors.bottom: parent.bottom
    x: Math.round(root.width * root.mark / 100) - 1
    width: 2; height: 14
    color: Theme.ink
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
