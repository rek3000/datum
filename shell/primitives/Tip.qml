import QtQuick
import Quickshell
import "../theme"

// Hover tip for its parent: one short line, and the shortcut if there is one.
// Use it only for something the screen does not say: the name behind an icon,
// a text that is cut off, a hidden action. Empty text shows no tip.
//   Tip { text: "Next month"; keys: ["PgDn"] }
//   Tip { text: parent.truncated ? parent.text : "" }
Item {
  id: root
  property string text: ""
  property var keys: []
  property Item target: parent
  // The item that feels the pointer. A MouseArea keeps the hover for itself,
  // so name the one that covers the target.
  property Item over: target
  property bool bar: false              // on the bar: beside the bar, not on it
  property bool side: false             // in a list: at its side, not on the next row
  readonly property bool usable: text !== "" && (target?.visible ?? false)
  onUsableChanged: if (!usable) Tips.leave(root)
  Component.onDestruction: Tips.leave(root)

  HoverHandler { parent: root.over; onHoveredChanged: hovered && root.usable ? Tips.enter(root) : Tips.leave(root) }

  LazyLoader {
    active: Tips.current === root
    PopupWindow {
      id: win
      readonly property bool right: root.side || onLeft
      readonly property bool onLeft: root.bar && Theme.barLeft
      readonly property point at: root.target.mapToItem(null, 0, 0)
      visible: true
      color: "transparent"
      mask: Region {}                   // clicks and scrolls go through
      implicitWidth: card.width + 1     // spare column and row, see Panel.qml
      implicitHeight: card.height + 1
      anchor.item: root.target
      // The item with a gap around it (on the bar: up to the bar's edge). A
      // tip with no room below flips above.
      anchor.rect.x: onLeft ? -at.x : right ? -Theme.gapS : 0
      anchor.rect.width: onLeft ? Theme.barWidth + Theme.gapS : root.target.width + (right ? 2 * Theme.gapS : 0)
      anchor.rect.y: right ? 0 : root.bar ? -at.y : -Theme.gapS
      anchor.rect.height: right ? root.target.height : root.bar ? Theme.barHeight + Theme.gapS : root.target.height + 2 * Theme.gapS
      anchor.edges: right ? Edges.Right : Edges.Bottom
      anchor.gravity: right ? Edges.Right : Edges.Bottom
      anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide

      Box {
        id: card
        over: true
        width: Math.ceil(line.width) + 20; height: Math.ceil(line.height) + 12
        color: Theme.paperRaised
        Row {
          id: line
          x: 10; y: 6
          spacing: 8
          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(Math.ceil(implicitWidth), 420)
            text: root.text; textFormat: Text.PlainText
            wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
            color: Theme.ink
            font.family: Theme.sans; font.pixelSize: Theme.sizeHint
            renderType: Text.NativeRendering
          }
          Row {
            visible: root.keys.length > 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater { model: root.keys; KeyCap { required property string modelData; text: modelData; ground: Theme.paperRaised } }
          }
        }
      }
    }
  }
}
