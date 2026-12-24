import QtQuick
import "../theme"

// Signal strength, four bars.
Row {
  property int signal: 0          // 0..100
  readonly property int lit: signal >= 75 ? 4 : signal >= 50 ? 3 : signal >= 25 ? 2 : 1
  spacing: 2
  height: 12
  Repeater {
    model: 4
    Rectangle {
      required property int index
      anchors.bottom: parent.bottom
      width: 3; height: 3 + index * 3
      color: index < parent.lit ? Theme.ink : Theme.inkFaint
    }
  }
}
