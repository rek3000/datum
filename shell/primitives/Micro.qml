import QtQuick
import "../theme"

// A micro-caps line: the small print on a station sheet. Mono, upper case,
// letter spaced, muted. dot marks the one live value in a read-out.
Row {
  id: root
  property string text: ""
  property alias tone: label.tone
  property bool dot: false
  property color tint: Theme.signal
  spacing: 6
  Rectangle {
    visible: root.dot
    width: 4; height: 4
    y: Math.round((root.height - height) / 2)
    color: root.tint
  }
  Label {
    id: label
    text: root.text
    size: Theme.sizeCaption
    font.family: Theme.mono
    font.capitalization: Font.AllUppercase
    font.letterSpacing: 1.1
  }
}
