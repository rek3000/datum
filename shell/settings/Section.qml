import QtQuick
import "../theme"
import "../primitives"

// A  POINTERS ........................ right
Item {
  id: root
  property string tag: ""
  property string name: ""
  property string note: ""
  width: parent?.width ?? 0
  height: 50
  Row {
    anchors.bottom: rule.top; anchors.bottomMargin: 6
    spacing: 10
    Label { text: root.tag; size: Theme.sizeCaption; tone: "muted" }
    Label { text: root.name; size: Theme.sizeCaption }
  }
  Label { anchors.right: parent.right; anchors.bottom: rule.top; anchors.bottomMargin: 6; text: root.note; size: Theme.sizeCaption; tone: "muted" }
  Rule { id: rule; anchors.bottom: parent.bottom; anchors.bottomMargin: 4; width: parent.width }
}
