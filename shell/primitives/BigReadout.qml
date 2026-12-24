import QtQuick
import "../theme"

// Key over a big number with a small unit beside it: scale contrast in one
// block, after the flight panel readouts. Values must be real data.
Column {
  property string key: ""
  property string value: ""
  property string unit: ""
  property int size: 46
  spacing: 6
  Row {
    spacing: 6
    Label { text: "☰"; tone: "muted" }
    Label { text: key; tone: "muted" }
  }
  Row {
    spacing: 6
    Text {
      text: value
      color: Theme.ink
      font.family: Theme.display; font.weight: Font.Medium
      font.pixelSize: size; font.letterSpacing: -size * 0.02
      font.features: { "tnum": 1 }
      renderType: Text.NativeRendering
    }
    Label { text: unit; tone: "muted"; y: 4 }
  }
}
