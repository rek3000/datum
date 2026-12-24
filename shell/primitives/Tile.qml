import QtQuick
import "../theme"

// Tile: the v3 frame (docs/design-v3.md). 1 px ink frame, 4 px corners.
// Options:
//   index  order of the tile on its surface ("001"), drawn in the top border.
//          Never a serial number.
//   title / meta  head row with a rule under it. inverse fills the head.
//   crop   corner crop marks in the body. Hero tile only, one per surface.
//   stub   tear-off column on the right: [[key, value], ...], read sideways.
// Children go into the body. Size the tile with width; height follows the
// body content unless set.
Item {
  id: root
  property string index: ""
  property string title: ""
  property string meta: ""
  property bool inverse: false
  property bool crop: false
  property var stub: []
  property int pad: Theme.gapM
  property color fill: Theme.paper
  property color ink: Theme.ink
  default property alias content: body.data
  readonly property alias body: body
  readonly property int headHeight: title || meta ? 32 : 0
  readonly property int stubWidth: stub.length ? stub.length * 26 + 16 : 0

  implicitWidth: 300
  implicitHeight: headHeight + pad * 2 + body.childrenRect.height + 2

  Rectangle {
    id: frame
    anchors.fill: parent
    radius: 4
    color: root.fill
    border.width: Theme.hairline
    border.color: root.ink
  }

  // head
  Item {
    visible: root.headHeight > 0
    x: 1; y: 1; width: parent.width - 2 - root.stubWidth; height: root.headHeight - 1
    Rectangle {
      anchors.fill: parent
      visible: root.inverse
      color: root.ink
      topLeftRadius: 3; topRightRadius: root.stubWidth ? 0 : 3
    }
    Label { x: 13; anchors.verticalCenter: parent.verticalCenter; text: root.title; tone: root.inverse ? "paper" : "ink" }
    Label {
      anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter }
      text: root.meta; tone: root.inverse ? "paper" : "muted"
    }
    Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: -1; width: parent.width; height: 1; color: root.ink }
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
      Rectangle { width: 10; height: 1; y: parent.b ? 9 : 0; color: root.ink }
      Rectangle { width: 1; height: 10; x: parent.r ? 9 : 0; color: root.ink }
    }
  }

  // stub: dashed tear line and rotated value columns
  Item {
    visible: root.stub.length > 0
    x: root.width - root.stubWidth; y: 1
    width: root.stubWidth; height: root.height - 2
    Column {
      spacing: 3
      Repeater {
        model: root.stub.length ? Math.max(0, Math.floor((root.height - 2) / 7)) : 0
        Rectangle { width: 1; height: 4; color: root.ink }
      }
    }
    Row {
      x: 8; y: 12; height: parent.height - 24
      Repeater {
        model: root.stub
        Item {
          id: col
          required property var modelData
          required property int index
          width: 26; height: parent.height
          Rectangle { visible: col.index > 0; width: 1; height: parent.height; color: Theme.inkFaint }
          Label {
            text: col.modelData[1]; tone: "ink"
            rotation: -90
            x: 13 - width / 2; y: width / 2 - height / 2
          }
          Label {
            text: col.modelData[0]; tone: "muted"; size: Theme.sizeCaption
            rotation: -90
            x: 13 - width / 2; y: col.height - width / 2 - height / 2
          }
        }
      }
    }
  }

  // index notch in the top border
  Rectangle {
    visible: root.index !== ""
    x: 14; y: -7; height: 13
    width: idx.implicitWidth + 10
    color: Theme.paper
    Rectangle { width: 1; height: parent.height; color: root.ink }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: root.ink }
    Label { id: idx; anchors.centerIn: parent; text: root.index; size: Theme.sizeCaption }
  }
}
