import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Now playing. The barcode is the output level over the last ~3.6 s, so it
// moves with the music and goes flat when paused. Hidden with no player.
Column {
  id: root
  width: 360
  spacing: 0
  visible: Media.present
  property bool live: true
  onLiveChanged: Media.active = live
  Component.onCompleted: Media.active = live
  Component.onDestruction: Media.active = false

  Item { width: parent.width; height: 18
    Label { text: "Now playing" }
    Label { anchors.right: parent.right; text: Media.fmt(Media.position) + " / " + Media.fmt(Media.length); tone: "muted" }
  }
  Item { width: 1; height: 8 }
  Rule { width: parent.width }
  Item { width: 1; height: 10 }
  Text {
    width: parent.width; elide: Text.ElideRight
    text: Media.title; color: Theme.ink
    font.family: Theme.sans; font.pixelSize: 19; font.weight: Font.Medium
    renderType: Text.NativeRendering
  }
  Text {
    width: parent.width; elide: Text.ElideRight
    text: Media.artist; color: Theme.inkMuted
    font.family: Theme.sans; font.pixelSize: Theme.sizeBody
    topPadding: 2; bottomPadding: 12
    renderType: Text.NativeRendering
  }
  // Barcode: one bar per sample, wide bars every 4th for rhythm.
  Item {
    id: code
    width: parent.width; height: 44
    readonly property real step: (width - 3) / (Media.levels.length - 1)
    Repeater {
      model: Media.levels.length
      Rectangle {
        required property int index
        x: Math.round(index * code.step)
        width: index % 4 === 0 ? 3 : 1
        height: Math.max(2, 44 * (0.08 + 0.92 * Media.levels[index]))
        y: code.height - height
        color: Theme.ink
      }
    }
  }
  Item { width: 1; height: 8 }
  Item {
    width: parent.width; height: 18
    component Btn: Label {
      signal clicked()
      MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: parent.clicked(); cursorShape: Qt.PointingHandCursor }
    }
    Btn { text: "Prev"; tone: "muted"; onClicked: Media.previous() }
    Btn { anchors.horizontalCenter: parent.horizontalCenter; text: Media.playing ? "❚❚ Pause" : "▶ Play"; onClicked: Media.toggle() }
    Btn { anchors.right: parent.right; text: "Next"; tone: "muted"; onClicked: Media.next() }
  }
}
