import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// 002 NOW PLAYING as a ticket: the stub shows position, length and volume.
// The barcode is the output level over the last 6 s. Hidden with no
// player.
Tile {
  id: root
  visible: Media.present
  property bool live: true
  onLiveChanged: Media.active = live
  Component.onCompleted: Media.active = live
  Component.onDestruction: Media.active = false
  index: "002"; title: "Now playing"
  stub: [["Time", Media.fmt(Media.position) + " / " + Media.fmt(Media.length)], ["Volume", Audio.muted ? "Muted" : Audio.volume + " %"]]
  // The turntable on the left turns while playing; the arm tracks position.
  Turntable {
    id: deck
    visible: root.body.width > 360         // no room for it at large scales
    width: 150; height: 124
    progress: Media.length > 0 ? Media.position / Media.length : 0
    playing: Media.playing
    angle: Theme.still ? 0 : Media.ticks * 7.5 % 360   // one turn in 4 s
  }
  Column {
    x: deck.visible ? deck.width + 20 : 0
    width: parent.width - x
    Text {
      width: parent.width; elide: Text.ElideRight
      Tip { text: parent.truncated ? parent.text : "" }
      text: Media.title; color: Theme.ink
      font.family: Theme.sans; font.pixelSize: 28; font.weight: Font.Medium; font.letterSpacing: -0.5
      renderType: Text.NativeRendering
    }
    Text {
      width: parent.width; elide: Text.ElideRight
      Tip { text: parent.truncated ? parent.text : "" }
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
          color: Theme.link
        }
      }
    }
    Item { width: 1; height: 10 }
    Item {
      width: parent.width; height: Theme.controlM
      component Btn: Cell { height: Theme.controlM; kind: "outline" }
      Btn { text: "Prev"; onClicked: Media.previous() }
      Btn { anchors.horizontalCenter: parent.horizontalCenter; text: Media.playing ? "❚❚ Pause" : "▶ Play"; onClicked: Media.toggle() }
      Btn { anchors.right: parent.right; text: "Next"; onClicked: Media.next() }
    }
  }
}
