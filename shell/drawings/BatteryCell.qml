import QtQuick
import "../theme"
import "../primitives"

// A battery: ten lit cells and the pole. Green, or red when low.
Item {
  id: root
  property real level: 0            // 0..100
  property bool low: false
  implicitHeight: 40
  Meter {
    width: parent.width - 8; height: parent.height
    divisions: 10; value: root.level
    tint: root.low ? Theme.signal : Theme.store
  }
  Rectangle { anchors.right: parent.right; y: parent.height * 0.3; width: 6; height: parent.height * 0.4; color: Theme.track }
}
