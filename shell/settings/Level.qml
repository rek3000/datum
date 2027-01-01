import QtQuick
import "../theme"
import "../primitives"

// A Fader with its value beside it, in the label font: dot-matrix digits are
// hard to read at this size. One width everywhere in Settings.
// kbStep(d) (← → on the focused row) emits nudged(d).
Row {
  id: root
  property real value: 0          // 0..100 on the scale
  property string text: ""        // number shown, "--" when unknown
  property string unit: ""        // small caps after the number: "%", "K"
  property string mode: "fill"
  property bool accent: false     // colored fill: the selected output, the night marker
  property color tint: Theme.ink      // Theme.link for volume (data channel)
  property bool muted: false
  property int faderWidth: 240
  signal moved(real value)
  signal nudged(int d)
  function kbStep(d) { nudged(d); }
  spacing: 14
  Fader {
    wheel: false
    width: root.faderWidth; anchors.verticalCenter: parent.verticalCenter
    value: root.value; mode: root.mode; tint: root.muted ? Theme.inkMuted : root.accent ? root.tint : Theme.ink
    onMoved: (v) => root.moved(v)
  }
  Row {
    width: 76; anchors.verticalCenter: parent.verticalCenter
    layoutDirection: Qt.RightToLeft
    spacing: 4
    Label { visible: root.unit !== ""; anchors.baseline: num.baseline; text: root.unit; size: Theme.sizeCaption; tone: "muted" }
    Text {
      id: num
      text: root.text
      color: root.muted ? Theme.inkMuted : Theme.ink
      font.family: Theme.sans; font.features: { "tnum": 1 }; font.pixelSize: Theme.sizeRow; font.weight: Font.Medium
      renderType: Text.NativeRendering
    }
  }
}
