import QtQuick
import "../theme"
import "../primitives"

// SECTION NAME ........................ note
Item {
  id: root
  property string tag: ""          // unused, kept for old pages
  property string name: ""
  property string note: ""
  width: parent?.width ?? 0
  height: 58
  Label { anchors.bottom: rule.top; anchors.bottomMargin: 7; text: root.name; size: Theme.sizeCaption; strong: true }
  Label { anchors.right: parent.right; anchors.bottom: rule.top; anchors.bottomMargin: 7; text: root.note; size: Theme.sizeCaption; tone: "muted" }
  Rule { id: rule; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; width: parent.width }
  // Red index tick at the start of the rule.
  Rectangle { anchors.bottom: rule.bottom; width: 16; height: 2; color: Theme.signal }
}
