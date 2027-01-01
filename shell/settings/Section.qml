import QtQuick
import "../theme"
import "../primitives"

// Name of a group of rows, and a note on the right. Page draws the surface of
// the group under it, down to the next Section, 16 px wider on both sides.
Item {
  id: root
  readonly property bool isSection: true
  property string name: ""
  property string note: ""
  width: parent?.width ?? 0
  height: 64
  Label { x: -4; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; text: root.name; size: Theme.sizeBody; strong: true }
  Label { anchors.right: parent.right; anchors.rightMargin: -4; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; text: root.note; tone: "muted" }
}
