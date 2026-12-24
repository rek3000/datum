import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Output device and each playing app, each with a fader. Click a name to
// mute it. Click another output to make it the default.
Panel {
  id: root
  numeric: true
  onNumber: (n) => Audio.setVolume(Audio.sink, Math.min(100, n))
  keyMap: [["Mute", "M"]]
  onKey: (e) => { if (e.key === Qt.Key_M) { Audio.toggleMute(Audio.sink); e.accepted = true; } }
  title: "Audio"
  right: Audio.streams.length + (Audio.streams.length === 1 ? " stream" : " streams")

  component Strip: Column {
    id: strip
    property var node
    property string name
    property bool selected: false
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
        text: (strip.selected ? "▶ " : "") + strip.name + (strip.muted ? " · muted" : "")
        tone: strip.muted ? "muted" : "ink"
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(strip.node) }
      }
      Text {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: strip.vol; color: strip.muted ? Theme.inkMuted : Theme.ink
        transform: Settle { value: strip.vol }
        font.family: Theme.dots; font.pixelSize: Theme.sizeReadout; font.weight: Font.Black
        renderType: Text.NativeRendering
      }
    }
    Fader {
      width: parent.width
      value: strip.vol
      accent: strip.selected && !strip.muted
      onMoved: (v) => Audio.setVolume(strip.node, v)
    }
  }

  Column {
    width: parent.width
    Strip { node: Audio.sink; name: Audio.name; selected: true }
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
        width: parent.width; height: 22
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Output"; tone: "muted" }
        Label {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, parent.width - 70); elide: Text.ElideRight
          text: Audio.nodeName(modelData)
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.setDefault(modelData) }
        }
      }
    }
    Item {
      width: parent.width; height: 22
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Input"; tone: "muted" }
      Label {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width - 70); elide: Text.ElideRight
        text: Audio.nodeName(Audio.source) + ((Audio.source?.audio?.muted ?? false) ? " · muted" : "")
        tone: (Audio.source?.audio?.muted ?? false) ? "muted" : "ink"
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(Audio.source) }
      }
    }
  }
}
