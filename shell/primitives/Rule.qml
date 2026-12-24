import QtQuick
import "../theme"

// Horizontal rule. weight: Theme.hairline or Theme.sectionRule. faint for rules inside panels.
Rectangle {
  property bool faint: false
  property int weight: Theme.hairline
  implicitWidth: 100
  implicitHeight: weight
  color: faint ? Theme.inkFaint : Theme.ink
}
