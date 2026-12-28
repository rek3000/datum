import QtQuick
import Quickshell.Services.Pipewire
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Output device and each playing app, each with a fader. The icon before
// a name mutes it. USE makes another output the default.
Panel {
  id: root
  keyMap: [["Volume", ["◀", "▶"], (i) => Audio.nudge(Audio.sink, i ? 5 : -5)], ["Mute", "M", () => Audio.toggleMute(Audio.sink)]]
    .concat(Audio.sinks.length > 1 ? [["Next output", "O", () => nextOutput()]] : [])
  onKey: (e) => {
    if (e.key === Qt.Key_M) Audio.toggleMute(Audio.sink);
    else if (e.key === Qt.Key_Left || e.key === Qt.Key_Right) Audio.nudge(Audio.sink, e.key === Qt.Key_Right ? 5 : -5);
    else if (e.key === Qt.Key_O && Audio.sinks.length > 1) nextOutput();
    else return;
    e.accepted = true;
  }
  function nextOutput() { Audio.setDefault(Audio.sinks[(Audio.sinks.indexOf(Audio.sink) + 1) % Audio.sinks.length]); }
  // Two streams of one app: "Zen 1", "Zen 2".
  function streamName(n) {
    const name = Audio.nodeName(n), same = Audio.streams.filter((s) => Audio.nodeName(s) === name);
    return same.length > 1 ? name + " " + (same.indexOf(n) + 1) : name;
  }
  title: "Audio"
  PwObjectTracker { objects: root.visible ? Audio.streams : [] }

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
      width: parent.width; height: Theme.controlS
      Cell {
        width: Theme.controlS; height: Theme.controlS; kind: "outline"
        tip: (strip.muted ? "Unmute " : "Mute ") + strip.name; tipKeys: strip.hero ? ["M"] : []
        onClicked: Audio.toggleMute(strip.node)
        PixelIcon { name: strip.muted ? "mute" : "vol"; color: parent.parent.textColor }
      }
      Label {
        x: Theme.controlS + 8
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 52; elide: Text.ElideRight
        text: strip.name + (strip.muted ? " · muted" : "")
        tone: strip.muted ? "muted" : "ink"
        Tip { text: parent.truncated ? parent.text : "" }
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
        Tip { over: speaker; text: Audio.muted ? "Unmute" : "Mute"; keys: ["M"] }
        MouseArea { id: speaker; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: Tips.dismiss(); onClicked: Audio.toggleMute(Audio.sink) }
      }
    }
    Item { width: 1; height: 6 }
    Strip { node: Audio.sink; name: Audio.name; selected: true; hero: true }
    Repeater {
      model: Audio.streams
      Strip { required property var modelData; node: modelData; name: root.streamName(modelData) }
    }
    Rule { width: parent.width; faint: true }
    Item { width: 1; height: 8 }
    // Other outputs: click to switch.
    Repeater {
      model: Audio.sinks.filter((n) => n !== Audio.sink)
      Item {
        required property var modelData
        width: parent.width; height: Theme.controlM
        Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 84; elide: Text.ElideRight; text: Audio.nodeName(modelData); tone: "muted"; Tip { text: parent.truncated ? parent.text : "" } }
        Button {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          height: 24; hitPad: 2; text: "Use"
          onClicked: Audio.setDefault(modelData)
        }
      }
    }
    Item {
      id: mic
      width: parent.width; height: 40
      readonly property bool off: Audio.source?.audio?.muted ?? false
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 60; spacing: 2
        Label { text: "Microphone" + (mic.off ? " · muted" : ""); tone: mic.off ? "muted" : "ink" }
        Label { width: parent.width; elide: Text.ElideRight; text: Audio.nodeName(Audio.source); caps: false; tone: "muted"; size: Theme.sizeCaption; Tip { text: parent.truncated ? parent.text : "" } }
      }
      // On: the microphone can hear you.
      Toggle {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        checked: !parent.off; onToggled: Audio.toggleMute(Audio.source)
      }
    }
    Item { width: 1; height: 12 }
    Button { width: parent.width; text: "Sound settings ▸"; onClicked: root.settings("sound") }
  }
}
