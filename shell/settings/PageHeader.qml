import QtQuick
import "../theme"
import "../primitives"

// Page header as a ticket (design-v3 board 14): title and summary, and a
// stub on the right with the page's live values, read sideways.
// stub: [[key, value], ...]; empty hides the stub.
Item {
  id: root
  property string title: ""
  property string summary: ""
  property var stub: []
  width: parent?.width ?? 0
  height: tile.height + 4

  Tile {
    id: tile
    x: -16; width: parent.width + 32
    pad: 24
    stub: root.stub
    // Room for the longest sideways value and its key.
    height: Math.max(implicitHeight, root.stub.length ? 152 : 0)
    Column {
      width: parent.width
      spacing: 8
      Text {
        text: root.title
        font.family: Theme.sans; font.pixelSize: Theme.sizePage; font.weight: Font.Medium; font.letterSpacing: -0.6
        color: Theme.ink; renderType: Text.NativeRendering
      }
      Text {
        width: Math.min(parent.width, 480)
        text: root.summary
        wrapMode: Text.WordWrap
        font.family: Theme.sans; font.pixelSize: Theme.sizeRow
        color: Theme.inkMuted; renderType: Text.NativeRendering
      }
    }
  }
}
