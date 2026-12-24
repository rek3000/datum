import QtQuick
import "../theme"
import "../primitives"

// PAGE 02 / 13 ............ WRITES <file>
// Title
// One-line summary
// ==== (2 px rule)
Column {
  id: root
  property int number: 1
  property int total: 13
  property string title: ""
  property string summary: ""
  property string writes: ""
  width: parent?.width ?? 0
  spacing: 0
  Item {
    width: parent.width; height: 14
    Label { text: "PAGE " + String(root.number).padStart(2, "0") + " / " + String(root.total).padStart(2, "0"); size: Theme.sizeCaption; tone: "muted" }
    Label { anchors.right: parent.right; text: root.writes ? "WRITES " + root.writes : ""; size: Theme.sizeCaption; tone: "muted" }
  }
  Item { width: 1; height: 8 }
  Text {
    text: root.title
    font.family: Theme.sans; font.pixelSize: 34; font.weight: Font.Medium; font.letterSpacing: -0.6
    color: Theme.ink; renderType: Text.NativeRendering
  }
  Item { width: 1; height: 6 }
  Text {
    width: parent.width
    text: root.summary
    wrapMode: Text.WordWrap
    font.family: Theme.sans; font.pixelSize: 14
    color: Theme.inkMuted; renderType: Text.NativeRendering
  }
  Item { width: 1; height: 18 }
  Rule { width: parent.width; weight: Theme.sectionRule }
}
