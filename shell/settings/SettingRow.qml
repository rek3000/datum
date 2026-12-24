import QtQuick
import "../theme"
import "../primitives"

// One setting: label (and hint) | current value | control.
// `control` is the default property, placed on the right.
Item {
  id: root
  property string label: ""
  property string hint: ""
  property string value: ""
  property bool dim: false
  property bool caps: true              // false for names: SSIDs, devices, commands
  property bool highlight: false        // search jumped here
  default property alias control: slot.data
  width: parent?.width ?? 0
  implicitHeight: Math.max(44, left.implicitHeight + 16, slot.childrenRect.height + 16)
  opacity: dim ? 0.45 : 1

  Rectangle {
    anchors.fill: parent; anchors.leftMargin: -10; anchors.rightMargin: -10
    color: Theme.paperRaised
    border.width: Theme.hairline; border.color: Theme.ink
    opacity: root.highlight ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.durDim / 2 } }
  }
  Column {
    id: left
    width: 300
    anchors.verticalCenter: parent.verticalCenter
    spacing: 3
    Label { text: root.label; caps: root.caps; width: parent.width; elide: Text.ElideRight }
    Text {
      visible: root.hint !== ""
      width: parent.width
      text: root.hint
      wrapMode: Text.WordWrap
      font.family: Theme.sans; font.pixelSize: 12
      color: Theme.inkMuted; renderType: Text.NativeRendering
    }
  }
  Label { x: 310; anchors.verticalCenter: parent.verticalCenter; text: root.value; tone: "muted" }
  Item {
    id: slot
    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width; height: childrenRect.height
  }
  Rule { anchors.bottom: parent.bottom; width: parent.width; faint: true }
}
