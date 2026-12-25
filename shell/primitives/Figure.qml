import QtQuick
import "../theme"

// Hero figure: a caption over one large thin number, unit after it.
// The caption carries the channel color (OP-1 style); the number stays ink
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
  spacing: -Math.round(size * 0.08)

  Label { visible: root.caption !== ""; text: root.caption; color: root.channel; size: Theme.sizeLabel }
  Row {
    spacing: 4
    Text {
      id: num
      text: root.value
      transform: Settle { value: root.value; distance: Math.round(root.size / 8) }
      color: root.critical ? Theme.signal : Theme.ink
      font.family: Theme.sans; font.weight: Theme.figureWeight
      font.pixelSize: root.size; font.letterSpacing: -root.size * 0.03
      font.features: { "tnum": 1 }
      renderType: Text.NativeRendering
    }
    Label {
      visible: root.unit !== ""
      anchors.baseline: num.baseline
      text: root.unit; tone: "muted"; caps: false
    }
  }
}
