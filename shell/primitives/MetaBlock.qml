import QtQuick
import "../theme"

// Caption over value. Values must be real data.
Column {
  property string caption: ""
  property string value: ""
  property bool mono: true
  spacing: 4
  Label { text: caption; tone: "muted"; size: Theme.sizeCaption }
  Text {
    text: value
    color: Theme.ink
    font.family: mono ? Theme.mono : Theme.sans
    font.pixelSize: Theme.sizeBody
    font.capitalization: mono ? Font.AllUppercase : Font.MixedCase
    renderType: Text.NativeRendering
  }
}
