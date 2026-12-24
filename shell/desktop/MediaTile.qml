import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 004 NOW PLAYING as a ticket: the stub repeats position, length and volume
// sideways. The barcode is the output level over the last ~3.6 s.
// Hidden with no player.
Tile {
  id: root
  visible: Media.present
  property bool live: true
  onLiveChanged: Media.active = live
  Component.onCompleted: Media.active = live
  Component.onDestruction: Media.active = false
  index: "004"; title: "Now playing"
  meta: Media.fmt(Media.position) + " / " + Media.fmt(Media.length)
  stub: [["Pos", Media.fmt(Media.position)], ["Len", Media.fmt(Media.length)], ["Vol", Audio.muted ? "Mute" : Audio.volume]]
  Column {
    width: parent.width
    Text {
      width: parent.width; elide: Text.ElideRight
      text: Media.title; color: Theme.ink
      font.family: Theme.sans; font.pixelSize: 28; font.weight: Font.Medium; font.letterSpacing: -0.5
      renderType: Text.NativeRendering
    }
    Text {
      width: parent.width; elide: Text.ElideRight
      text: Media.artist; color: Theme.inkMuted
      font.family: Theme.sans; font.pixelSize: Theme.sizeBody
      topPadding: 4; bottomPadding: 14
      renderType: Text.NativeRendering
    }
    Item {
      id: code
      width: parent.width; height: 40
      readonly property real step: (width - 3) / Math.max(1, Media.levels.length - 1)
      Repeater {
        model: Media.levels.length
        Rectangle {
          required property int index
          x: Math.round(index * code.step)
          width: index % 4 === 0 ? 3 : 1
          height: Math.max(2, 40 * (0.08 + 0.92 * Media.levels[index]))
          y: code.height - height
          color: Theme.ink
        }
      }
    }
    Item { width: 1; height: 10 }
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
}
