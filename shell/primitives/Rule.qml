import QtQuick
import Quickshell
import "../theme"

// A straight line, horizontal or vertical. weight: Theme.hairline or
// Theme.sectionRule. faint for lines inside panels.
// It is a whole number of device pixels thick, wherever it stands. Without
// that, Qt draws a 1 px line 1 or 2 device pixels thick at 125 %. end: the
// line keeps to the bottom (or right) side of its place, for a line on the
// far edge of a box.
Rectangle {
  id: root
  property bool faint: false
  property bool vertical: false
  property bool end: false
  property int weight: Theme.hairline
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  readonly property real fit: Math.max(1, Math.round(weight * k)) / Math.max(1, weight * k)
  implicitWidth: vertical ? weight : 100
  implicitHeight: vertical ? 100 : weight
  color: faint ? Theme.inkFaint : Theme.ink
  // Not quite solid: Qt leaves out what is under a solid item, counted in
  // whole logical pixels, and the line is thinner than that.
  opacity: 0.999
  transform: [
    Scale {
      xScale: root.vertical ? root.fit : 1; yScale: root.vertical ? 1 : root.fit
      origin.x: root.end ? root.width : 0; origin.y: root.end ? root.height : 0
    },
    // Keeps a line that starts on half a device pixel from rounding both ways,
    // and makes the four lines of a Box round alike.
    Translate { x: 0.02; y: 0.02 }
  ]
}
