import QtQuick
import "../theme"

// One key: a small block with the key name. The one way to show a key anywhere
// in the shell. ink is the color of the text, and the block is a little of the
// same color, so it fits on any fill. down: pressed look.
Rectangle {
  id: root
  property string text: ""
  property color ink: Theme.ink
  property bool hot: false              // the pointer is on it
  property bool down: false
  implicitWidth: Math.max(20, Math.ceil(label.implicitWidth) + 10)
  implicitHeight: 20
  color: Qt.alpha(ink, down ? 0.5 : hot ? 0.28 : 0.14)
  Label {
    id: label
    anchors.centerIn: parent
    text: root.text; size: Theme.sizeCaption; strong: true
    font.family: Theme.mono
    color: root.ink
  }
}
