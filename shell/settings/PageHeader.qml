import QtQuick
import "../theme"
import "../primitives"

// Title and a one-line summary.
Column {
  id: root
  property string title: ""
  property string summary: ""
  width: parent?.width ?? 0
  spacing: 6
  Text {
    text: root.title
    font.family: Theme.sans; font.pixelSize: Theme.sizePage; font.weight: Font.Medium; font.letterSpacing: -0.6
    color: Theme.ink; renderType: Text.NativeRendering
  }
  Text {
    width: parent.width
    text: root.summary
    wrapMode: Text.WordWrap
    font.family: Theme.sans; font.pixelSize: Theme.sizeRow
    color: Theme.inkMuted; renderType: Text.NativeRendering
  }
  Item { width: 1; height: 8 }
}
