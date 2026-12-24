import QtQuick
import "../theme"
import "../primitives"

// Head of a framed group (design-v3 board 14):
//   ┌ 01 ┐────────────────────────────┐
//   SECTION NAME              note
//   ├─────────────────────────────────┤
// Page draws the frame from this head down to the next Section and sets
// `number`, the group's order on the page. The frame and the rule stand
// 16 px out from the rows on both sides.
Item {
  id: root
  readonly property bool isSection: true
  property string tag: ""          // unused, kept for old pages
  property string name: ""
  property string note: ""
  property int number: 0
  width: parent?.width ?? 0
  height: 60
  Label { anchors.left: parent.left; anchors.leftMargin: -2; anchors.bottom: rule.top; anchors.bottomMargin: 9; text: root.name; size: Theme.sizeCaption; strong: true }
  Label { anchors.right: parent.right; anchors.rightMargin: -2; anchors.bottom: rule.top; anchors.bottomMargin: 9; text: root.note; size: Theme.sizeCaption; tone: "muted" }
  Rectangle { id: rule; x: -16; anchors.bottom: parent.bottom; width: parent.width + 32; height: Theme.hairline; color: Theme.ink }
  // index notch in the frame's top border
  Rectangle {
    visible: root.number > 0
    x: -2; y: 22; height: 13
    width: idx.implicitWidth + 10
    color: Theme.paper
    Rectangle { width: 1; height: parent.height; color: Theme.ink }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.ink }
    Label { id: idx; anchors.centerIn: parent; text: String(root.number).padStart(2, "0"); size: Theme.sizeCaption }
  }
}
