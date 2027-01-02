import QtQuick
import "../theme"
import "../primitives"

// Page header: title, a one-line summary, live values and the main drawing, on
// the page itself and not in a card. stub: [[key, value], ...].
// hero: the page's main value as a figure and drawing (like the panels).
Item {
  id: root
  property string title: ""
  property string summary: ""
  property var stub: []
  property Component hero: null
  property Component aside: null     // small drawing on the right, beside the title
  width: parent?.width ?? 0
  implicitHeight: Math.max(col.implicitHeight, side.visible ? side.height : 0) + 32
  height: implicitHeight

  Column {
    id: col
    x: 4; y: 8
    spacing: 6
    width: parent.width - (side.visible ? side.width + 32 : 0) - 4
    // The words and the numbers, beside the drawing.
    Column {
      id: head
      spacing: 6
      width: parent.width
      Text {
        text: root.title
        font.family: Theme.sans; font.pixelSize: Theme.sizePage; font.weight: Font.Medium; font.letterSpacing: -0.6
        color: Theme.ink; renderType: Text.NativeRendering
      }
      Text {
        visible: root.summary !== ""
        width: Math.min(parent.width, 560)
        text: root.summary
        wrapMode: Text.WordWrap
        font.family: Theme.sans; font.pixelSize: Theme.sizeRow
        color: Theme.inkMuted; renderType: Text.NativeRendering
      }
      Row {
        visible: root.stub.length > 0
        spacing: 28
        Repeater {
          model: root.stub
          Column {
            required property var modelData
            spacing: 2
            Label { text: modelData[0]; tone: "muted"; size: Theme.sizeCaption }
            Label { text: modelData[1]; strong: true; size: Theme.sizeBody }
          }
        }
      }
    }
    Loader { width: parent.width; sourceComponent: root.hero; active: root.hero !== null }
  }
  Loader {
    id: side
    anchors.right: parent.right; anchors.rightMargin: 4
    anchors.verticalCenter: head.verticalCenter
    sourceComponent: root.aside; active: root.aside !== null
  }
  Rule { y: parent.height - height; width: parent.width; x: 0 }
}
