import QtQuick
import "../theme"

// Key legend row: SELECT : ▲ ▼   OPEN : ↵
// Set fill to a width to spread the pairs edge to edge (justified).
Row {
  id: root
  property var pairs: []   // [[action, key], ...]
  property real fill: 0
  readonly property real itemsWidth: { let w = 0; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (it) w += it.width; } return w; }
  spacing: fill > 0 && pairs.length > 1 ? Math.max(12, Math.floor((fill - itemsWidth) / (pairs.length - 1))) : 28
  Repeater {
    id: rep
    model: root.pairs
    Row {
      required property var modelData
      spacing: 0
      Label { text: modelData[0] + " : "; size: Theme.sizeCaption; tone: "muted" }
      Label { text: modelData[1]; size: Theme.sizeCaption; strong: true }
    }
  }
}
