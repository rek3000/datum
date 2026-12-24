import QtQuick
import "../theme"
import "../primitives"

// ◀ value ▶
Row {
  id: root
  property string text: ""
  property int textWidth: 190
  signal step(int delta)
  spacing: 6
  Cell { kind: "outline"; text: "◀"; onClicked: root.step(-1) }
  Label { width: root.textWidth; height: 20; horizontalAlignment: Text.AlignHCenter; text: root.text; size: 12 }
  Cell { kind: "outline"; text: "▶"; onClicked: root.step(1) }
}
