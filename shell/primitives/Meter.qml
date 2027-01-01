import QtQuick
import Quickshell
import "../theme"

// A value 0..100 as a row of segments, lit up to the value.
// mode "fill": levels. mode "marker": one lit bar at the value, for a position
// on a scale (color temperature).
// The last segment is lit in part, so the edge is exact.
Item {
  id: root
  property real value: 50
  property string mode: "fill"
  property int divisions: Math.max(5, Math.round(width / 10))
  property bool accent: true           // colored; ink when false
  property color tint: Theme.ink       // a data channel color (Theme.link, ...)
  property real mark: -1               // a limit on the scale, 0..100: a line past the edges
  // While dragging (Fader), draw the pointer's value at once, not animated
  // and not waiting for the service to echo it back.
  property bool live: false
  property real liveValue: 0
  property real shown: Math.max(0, Math.min(100, live ? liveValue : value))
  Behavior on shown { enabled: !root.live; Ease { } }
  readonly property color lit: accent ? tint : Theme.ink
  implicitWidth: 240
  implicitHeight: 16

  Item {
    visible: root.mode === "fill"
    width: root.width * root.shown / 100; height: root.height
    Glow { tint: root.lit }
  }
  // Segments start and end on whole device pixels, so the gaps are even. The
  // 0.03 keeps a scale that starts on half a pixel from rounding both ways.
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  Repeater {
    model: root.divisions
    Rectangle {
      id: seg
      required property int index
      readonly property int from: Math.round(index * root.width * root.k / root.divisions)
      readonly property int to: Math.round((index + 1) * root.width * root.k / root.divisions)
      x: (from + 0.03) / root.k
      width: (to - from - (index < root.divisions - 1 ? Math.round(2 * root.k) : 0)) / root.k
      height: root.height
      color: Theme.track
      Rectangle {
        visible: root.mode === "fill" && width > 0
        width: Math.max(0, Math.min(seg.width, root.width * root.shown / 100 - seg.x)); height: parent.height
        color: root.lit
      }
    }
  }
  Rectangle {
    visible: root.mode === "marker"
    x: (root.width - width) * root.shown / 100; y: -3
    width: 4; height: root.height + 6
    color: root.lit
    Glow { tint: root.lit }
  }
  Rectangle {
    visible: root.mark >= 0
    x: Math.round(root.width * root.mark / 100) - 1; y: -4
    width: 2; height: root.height + 8
    color: Theme.ink
  }
}
