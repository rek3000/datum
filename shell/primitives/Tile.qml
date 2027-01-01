import QtQuick
import "../theme"

// Tile: the v3 frame (docs/design-v3.md). 1 px ink frame.
// Options:
//   index  order of the tile on its surface ("001"), drawn in the top border.
//          Never a serial number.
//   title / meta  head row with a rule under it. inverse fills the head.
//   crop   corner crop marks in the body. Hero tile only, one per surface.
//   stub   tear-off column on the right: [[key, value], ...]. One row per
//          pair, key over value, read across.
// Children go into the body. Size the tile with width; height follows the
// body content unless set.
Item {
  id: root
  property string index: ""
  property string title: ""
  property string meta: ""
  property int metaInset: 13          // more when something sits at the right of the head
  property bool inverse: false
  property bool crop: false
  property var stub: []
  property int pad: Theme.gapM
  property color fill: Theme.paper
  property color ink: Theme.ink
  default property alias content: body.data
  readonly property alias body: body
  readonly property int headHeight: title || meta ? 36 : 0
  // Two columns of pairs past two, so the stub stays short.
  readonly property int stubCols: stub.length > 2 ? 2 : 1
  readonly property int stubWidth: stub.length ? stubCols * 136 + 30 : 0

  implicitWidth: 300
  implicitHeight: Math.max(headHeight + pad * 2 + body.childrenRect.height + 2, stub.length ? stubCol.implicitHeight + 32 : 0)

  Box {
    id: frame
    anchors.fill: parent
    color: root.fill
    stroke: root.ink
  }

  // head
  Item {
    visible: root.headHeight > 0
    x: 1; y: 1; width: parent.width - 2 - root.stubWidth; height: root.headHeight - 1
    Rectangle { x: -1; y: -1; width: parent.width + (root.stubWidth ? 1 : 2); height: parent.height + 2; visible: root.inverse; color: root.ink }
    Label { x: 13; anchors.verticalCenter: parent.verticalCenter; text: root.title; tone: root.inverse ? "paper" : "ink" }
    Label {
      anchors { right: parent.right; rightMargin: root.metaInset; verticalCenter: parent.verticalCenter }
      text: root.meta; tone: root.inverse ? "paper" : "muted"
    }
    Rule { x: -1; y: parent.height; width: parent.width + (root.stubWidth ? 1 : 2); color: root.ink }
  }

  Item {
    id: body
    x: root.pad + 1
    y: root.headHeight + root.pad + 1
    width: root.width - root.pad * 2 - 2 - root.stubWidth
    height: root.height - root.headHeight - root.pad * 2 - 2
  }

  // crop marks, inset 8 px from the body area
  Repeater {
    model: root.crop ? 4 : 0
    Item {
      required property int index
      readonly property bool r: index % 2 === 1
      readonly property bool b: index >= 2
      width: 10; height: 10
      x: r ? root.width - root.stubWidth - 18 : 8
      y: b ? root.height - 18 : root.headHeight + 8
      Rule { width: 10; y: parent.b ? 9 : 0; color: root.ink }
      Rule { vertical: true; height: 10; x: parent.r ? 9 : 0; color: root.ink }
    }
  }

  // stub: dashed tear line, then key over value for each pair
  Item {
    visible: root.stub.length > 0
    x: root.width - root.stubWidth; y: 1
    width: root.stubWidth; height: root.height - 2
    Column {
      spacing: 3
      Repeater {
        model: root.stub.length ? Math.max(0, Math.floor((root.height - 2) / 7)) : 0
        Rule { vertical: true; height: 4; color: root.ink }
      }
    }
    Grid {
      id: stubCol
      x: 16; width: parent.width - 28
      anchors.verticalCenter: parent.verticalCenter
      columns: root.stubCols
      rowSpacing: 10; columnSpacing: 0
      Repeater {
        model: root.stub
        Column {
          id: pair
          required property var modelData
          width: stubCol.width / root.stubCols
          spacing: 2
          Label { text: pair.modelData[0]; tone: "muted"; size: Theme.sizeCaption }
          Label { width: parent.width; text: pair.modelData[1]; tone: "ink"; elide: Text.ElideRight }
        }
      }
    }
  }

  // index notch in the top border
  Rectangle {
    visible: root.index !== ""
    x: 14; y: -9; height: 17
    width: Math.ceil(idx.implicitWidth) + 10
    color: Theme.paper
    Rule { vertical: true; height: parent.height; color: root.ink }
    Rule { anchors.right: parent.right; vertical: true; height: parent.height; color: root.ink; end: true }
    Label { id: idx; anchors.centerIn: parent; text: root.index; size: Theme.sizeCaption }
  }
}
