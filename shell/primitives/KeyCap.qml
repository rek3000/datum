import QtQuick
import "../theme"

// One key drawn as a small cap: [ESC], [CTRL+S]. The one way to show a key
// anywhere in the shell. `ink` is the color of the text and outline, so a
// cap inside a filled button can follow the button. down: pressed look.
Rectangle {
  id: root
  property string text: ""
  property color ink: Theme.ink
  property color fill: "transparent"
  property bool down: false
  implicitWidth: Math.max(Theme.controlS, label.implicitWidth + 10)
  implicitHeight: 20
  radius: Theme.radiusCell
  color: down ? ink : fill
  border.width: Theme.hairline
  border.color: Qt.alpha(ink, 0.55)
  Label {
    id: label
    anchors.centerIn: parent
    text: root.text; size: Theme.sizeCaption; strong: true
    color: root.down ? Theme.paper : root.ink
  }
}
