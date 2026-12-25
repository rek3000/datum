import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Output device and each playing app, each with a fader. Click a name to
// mute it. USE makes another output the default.
Panel {
  id: root
  numeric: true
  onNumber: (n) => Audio.setVolume(Audio.sink, Math.min(100, n))
  keyMap: [["Mute", "M", () => Audio.toggleMute(Audio.sink)]]
  onKey: (e) => { if (e.key === Qt.Key_M) { Audio.toggleMute(Audio.sink); e.accepted = true; } }
  title: "Audio"

  component Strip: Column {
    id: strip
    property var node
    property string name
    property bool selected: false
    property bool hero: false           // the figure above already shows the number
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property int vol: Math.round((node?.audio?.volume ?? 0) * 100)
    width: parent.width
    spacing: 4
    bottomPadding: 12
    Item {
      width: parent.width; height: 18
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 60; elide: Text.ElideRight
        text: strip.name + (strip.muted ? " · muted" : "")
        tone: strip.muted ? "muted" : "ink"
        font.underline: nameHov.containsMouse
        MouseArea { id: nameHov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(strip.node) }
      }
      Digits {
        visible: !strip.hero
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: strip.vol; color: strip.muted ? Theme.inkMuted : Theme.ink
        font.family: Theme.dots; font.pixelSize: Theme.sizeReadout; font.weight: Font.Black
      }
    }
    Fader {
      width: parent.width
      value: strip.vol
      accent: strip.selected && !strip.muted
      tint: Theme.link
      onMoved: (v) => Audio.setVolume(strip.node, v)
    }
  }

  Column {
    width: parent.width
    // The default output as a hero: speaker drawing and the volume figure.
    Item {
      width: parent.width; height: vol.height
      Figure {
        id: vol
        caption: Audio.muted ? "Muted" : "Volume"
        value: Audio.volume; unit: "%"
        channel: Theme.link
      }
      Speaker {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
        level: Audio.volume; muted: Audio.muted
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(Audio.sink) }
      }
    }
    Item { width: 1; height: 6 }
    Strip { node: Audio.sink; name: Audio.name; selected: true; hero: true }
    Repeater {
      model: Audio.streams
      Strip { required property var modelData; node: modelData; name: Audio.nodeName(modelData) }
    }
    Rule { width: parent.width; faint: true }
    Item { width: 1; height: 8 }
    // Other outputs: click to switch.
    Repeater {
      model: Audio.sinks.filter((n) => n !== Audio.sink)
      Item {
        required property var modelData
        width: parent.width; height: 28
        Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; elide: Text.ElideRight; text: Audio.nodeName(modelData); tone: "muted" }
        Cell {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          width: 52; height: 22; hitPad: 3; kind: "outline"; text: "Use"
          onClicked: Audio.setDefault(modelData)
        }
      }
    }
    Item {
      width: parent.width; height: 28
      readonly property bool off: Audio.source?.audio?.muted ?? false
      Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; elide: Text.ElideRight; text: "Input " + Audio.nodeName(Audio.source); tone: parent.off ? "muted" : "ink" }
      Cell {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 52; height: 22; hitPad: 3; kind: parent.off ? "inverse" : "outline"; text: parent.off ? "Muted" : "Mute"
        onClicked: Audio.toggleMute(Audio.source)
      }
    }
  }
}
