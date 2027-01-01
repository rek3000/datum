import QtQuick
import "../theme"

// Hero figure: a caption over one large number in dots, unit after it.
// The caption carries the channel color of its kind of value; the number stays ink
// unless it is in a critical state, when it turns signal.
//   Figure { caption: "Charge"; value: "84"; unit: "%"; channel: Theme.store }
Column {
  id: root
  property string caption: ""
  property string value: ""
  property string unit: ""
  property color channel: Theme.ink
  property bool critical: false
  property int size: Theme.sizeFigure
  spacing: 0

  Label { visible: root.caption !== ""; text: root.caption; color: root.channel; size: Theme.sizeHint; font.weight: Font.Medium }
  Row {
    spacing: 4
    Digits {
      id: num
      text: root.value
      distance: Math.round(root.size / 8)
      color: root.critical ? Theme.signal : Theme.ink
      glow: !root.critical
      font.family: Theme.dots; font.weight: Font.Black
      font.pixelSize: root.size; font.letterSpacing: -root.size * 0.02
    }
    Label {
      visible: root.unit !== ""
      anchors.baseline: num.baseline
      text: root.unit; tone: "muted"; size: Math.round(root.size * 0.36)
    }
  }
}
