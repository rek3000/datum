import QtQuick
import "../theme"

// The lit bar that marks the current one of several: under a workspace, a tab
// or a choice, and on the left of a row in a list (side).
Rectangle {
  property bool side: false
  color: Theme.ink
  x: side ? 0 : 6
  y: side ? 6 : parent.height - height
  width: side ? 3 : parent.width - 12
  height: side ? parent.height - 12 : 3
  Glow {}
}
