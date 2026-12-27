import QtQuick
import "../theme"
import "../primitives"

// Page header as a ticket (design-v3 board 14): title and summary, and a
// stub on the right with the page's live values, read sideways.
// stub: [[key, value], ...]; empty hides the stub.
// hero: the page's main value as a figure and drawing (like the panels),
// under the summary. A value in the hero is not repeated in the stub.
Item {
  id: root
  property string title: ""
  property string summary: ""
  property var stub: []
  property Component hero: null
  property Component aside: null     // small drawing on the right, beside the title
  width: parent?.width ?? 0
  height: tile.height + 4

  Tile {
    id: tile
    x: -16; width: parent.width + 32
    pad: 24
    stub: root.stub
    Loader { id: side; anchors.right: parent.right; sourceComponent: root.aside; active: root.aside !== null }
    Column {
      width: parent.width - (side.width ? side.width + 24 : 0)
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
      Item { visible: root.hero !== null; width: 1; height: 8 }
      Loader { width: parent.width; sourceComponent: root.hero; active: root.hero !== null }
    }
  }
}
