import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"
import "../drawings/art.js" as Art

// Now playing: title, artist, the output level of the last seconds as lit
// bars, where the song is, and the controls. Hidden with no player.
Tile {
  id: root
  visible: Media.present
  property bool live: true
  property bool floating: false      // on a wallpaper: rounded, translucent
  onLiveChanged: Media.active = live
  Component.onCompleted: Media.active = live
  Component.onDestruction: Media.active = false
  pad: 20
  fill: floating ? Qt.alpha(Theme.paperRaised, 0.86) : Theme.surface
  radius: floating ? Theme.roundTile : 0

  // The cairn of the song: the same song always has the same stones.
  Dots { pitch: 5.6; rows: Art.cairn(Media.title || "song", 12) }
  Item {
    x: 88; width: parent.width - x; height: 68
    component Line: Text {
      elide: Text.ElideRight; textFormat: Text.PlainText
      font.family: Theme.sans
      renderType: Text.NativeRendering
      Tip { text: parent.truncated ? parent.text : "" }
    }
    Line { id: name; width: Math.min(implicitWidth, buttons.x - 24 - (by.text ? 80 : 0)); text: Media.title; color: Theme.ink; font.pixelSize: 19; font.weight: Font.Medium }
    Line { id: by; x: name.width + 12; anchors.baseline: name.baseline; width: Math.max(0, Math.min(implicitWidth, buttons.x - 24 - x)); text: Media.artist; color: Theme.inkMuted; font.pixelSize: Theme.sizeHint }
    // Blocks of 4 px: the height moves in whole blocks, as on a level display.
    Item {
      id: code
      y: 30; width: buttons.x - 24; height: 16
      readonly property int shown: Math.min(Media.levels.length, Math.floor(width / 6))
      Repeater {
        model: code.shown
        Rectangle {
          required property int index
          x: index * 6; width: 4
          height: 4 * Math.max(1, Math.round(4 * Media.levels[Media.levels.length - code.shown + index]))
          anchors.verticalCenter: parent.verticalCenter
          color: height > 4 ? Theme.link : Theme.track
        }
      }
    }
    Meter { y: 52; width: buttons.x - 24; height: 4; divisions: 1; visible: Media.length > 0; value: 100 * Media.position / Math.max(1, Media.length); tint: Theme.link }
    Label { y: 58; text: Media.length > 0 ? Media.fmt(Media.position) + " / " + Media.fmt(Media.length) : ""; tone: "muted"; size: Theme.sizeCaption }
    Row {
      id: buttons
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      spacing: 6
      component Btn: Cell {
        property string icon
        width: 44; height: 40; kind: "outline"
        PixelIcon { name: parent?.parent?.icon ?? ""; color: parent?.parent?.textColor ?? Theme.ink }
      }
      Btn { icon: "prev"; tip: "Previous"; onClicked: Media.previous() }
      Btn { icon: Media.playing ? "pause" : "play"; width: 56; kind: "inverse"; tip: Media.playing ? "Pause" : "Play"; onClicked: Media.toggle() }
      Btn { icon: "next"; tip: "Next"; onClicked: Media.next() }
    }
  }
}
