import QtQuick
import "../theme"

// A surface on the screen, with room inside. A fill and no outline.
//   title / meta  a quiet head line. lead: a strong word before the title.
//   on     the current one of several: a lit bar along the bottom.
//   stub   facts on the right: [[key, value], ...], key over value.
// Children go into the body. Size the tile with width; height follows the
// body content unless set.
Item {
  id: root
  property string lead: ""
  property string title: ""
  property string meta: ""
  property bool on: false
  property var stub: []
  property int pad: Theme.gapM
  // floating: a tile that sits on a wallpaper: rounded corners (Theme.roundTile)
  // and the translucent Theme.glass fill. Square corners are the rule; this is
  // the one exception, and it belongs to floating, not to the wallpaper.
  property bool floating: false
  property color fill: floating ? Theme.glass : Theme.surface
  readonly property int radius: floating ? Theme.roundTile : 0
  default property alias content: body.data
  readonly property alias body: body
  readonly property int headHeight: lead || title || meta ? 36 : 0
  // Two columns of pairs past two, so the stub stays short.
  readonly property int stubCols: stub.length > 2 ? 2 : 1
  readonly property int stubWidth: stub.length ? stubCols * 136 + 16 : 0

  implicitWidth: 300
  implicitHeight: Math.max(headHeight + pad * 2 + body.childrenRect.height, stub.length ? stubCol.implicitHeight + 32 : 0)

  Rectangle { anchors.fill: parent; color: root.fill; radius: root.radius }

  Item {
    visible: root.headHeight > 0
    width: parent.width - root.stubWidth; height: root.headHeight
    Row {
      x: 12; height: parent.height; spacing: 10
      Label { visible: text !== ""; height: parent.height; text: root.lead; strong: true; size: Theme.sizeBody; tone: root.on ? "ink" : "muted" }
      Label { height: parent.height; text: root.title; tone: root.on ? "ink" : "muted" }
    }
    Label { anchors { right: parent.right; rightMargin: 12 } height: parent.height; text: root.meta; tone: "muted" }
  }

  Item {
    id: body
    x: root.pad
    y: root.headHeight + root.pad
    width: root.width - root.pad * 2 - root.stubWidth
    height: root.height - root.headHeight - root.pad * 2
  }

  Grid {
    id: stubCol
    visible: root.stub.length > 0
    x: root.width - root.stubWidth; width: root.stubWidth - 12
    anchors.verticalCenter: parent.verticalCenter
    columns: root.stubCols
    rowSpacing: 12
    Repeater {
      model: root.stub
      MetaBlock {
        required property var modelData
        width: stubCol.width / root.stubCols; limit: width - 8
        caption: modelData[0]; value: modelData[1]
      }
    }
  }

  Lit { visible: root.on; x: 0; width: parent.width }
}
