import QtQuick
import "../theme"

// Corner ticks: an open frame. Marks the four corners of its parent area
// instead of drawing a full box, so the grid shows and the content breathes.
// Fill the parent: Ticks { anchors.fill: parent }.
Item {
  id: root
  property int len: 10
  property color color: Theme.ink
  property int inset: 0
  Repeater {
    model: 4
    Item {
      required property int index
      readonly property bool r: index % 2 === 1
      readonly property bool b: index >= 2
      x: r ? root.width - root.len - root.inset : root.inset
      y: b ? root.height - root.len - root.inset : root.inset
      width: root.len; height: root.len
      Rectangle { width: root.len; height: 1; y: parent.b ? root.len - 1 : 0; color: root.color }
      Rectangle { width: 1; height: root.len; x: parent.r ? root.len - 1 : 0; color: root.color }
    }
  }
}
