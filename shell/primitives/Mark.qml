import QtQuick
import "../theme"

// DATUM mark: 2x2 grid, filled on the diagonal.
Grid {
  property int size: 7
  columns: 2
  spacing: 2
  Repeater {
    model: [true, false, false, true]
    Box {
      required property bool modelData
      width: size; height: size
      color: modelData ? Theme.ink : "transparent"
      line: modelData ? 0 : Theme.hairline
    }
  }
}
