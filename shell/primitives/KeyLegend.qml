import QtQuick
import "../theme"

// Key legend row: SELECT : ▲ ▼   OPEN : ↵
Row {
  property var pairs: []   // [[action, key], ...]
  spacing: 28
  Repeater {
    model: parent.pairs
    Row {
      required property var modelData
      spacing: 0
      Label { text: modelData[0] + " : "; size: Theme.sizeCaption; tone: "muted" }
      Label { text: modelData[1]; size: Theme.sizeCaption; strong: true }
    }
  }
}
