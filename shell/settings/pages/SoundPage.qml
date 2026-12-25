import QtQuick
import Quickshell.Services.Pipewire
import "../../theme"
import "../../primitives"
import "../../services"
import ".."
import "../../drawings"

// Output and input devices, their volume, and each app that plays.
Page {
  id: root
  stub: [["OUTPUT", (Audio.name || "…").toUpperCase()]]
  hero: Audio.ready ? heroC : null
  Component {
    id: heroC
    Item {
      width: parent?.width ?? 0; height: fig.height
      Figure { id: fig; caption: Audio.muted ? "Muted" : "Volume"; value: Audio.volume; unit: "%"; channel: Theme.link }
      Speaker {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
        level: Audio.volume; muted: Audio.muted
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute(Audio.sink) }
      }
    }
  }
  // Same slider and read-out as the bar's Audio panel. The default output
  // is red there and here.
  component Vol: Row {
    id: lv
    property var node
    property bool accent: false
    readonly property int vol: Math.round((node?.audio?.volume ?? 0) * 100)
    readonly property bool muted: node?.audio?.muted ?? false
    spacing: 12
    Level {
      anchors.verticalCenter: parent.verticalCenter
      faderWidth: 200
      value: lv.vol; text: lv.vol; muted: lv.muted; accent: lv.accent; tint: Theme.link
      onMoved: (v) => Audio.setVolume(lv.node, v)
      onNudged: (d) => Audio.setVolume(lv.node, Math.max(0, Math.min(100, lv.vol + d * 5)))
    }
    Cell { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 64; implicitHeight: 28; kind: lv.muted ? "inverse" : "outline"; text: lv.muted ? "MUTED" : "MUTE"; onClicked: Audio.toggleMute(lv.node)
      function kbActivate() { Audio.toggleMute(lv.node); } }
  }

  Section { name: "OUTPUT" }
  SettingRow {
    label: "Volume"
    hint: Audio.name
    Vol { node: Audio.sink; accent: true }
  }
  Repeater {
    model: Audio.sinks
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.sink
      label: Audio.nodeName(modelData)
      Cell { implicitWidth: 80; implicitHeight: 28; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "IN USE" : "USE"; onClicked: Audio.setDefault(modelData); function kbActivate() { Audio.setDefault(modelData); } }
    }
  }

  Section { name: "INPUT" }
  SettingRow {
    label: "Volume"
    hint: Audio.nodeName(Audio.source)
    Vol { node: Audio.source }
  }
  Repeater {
    model: Audio.sources
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.source
      label: Audio.nodeName(modelData)
      Cell { implicitWidth: 80; implicitHeight: 28; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "IN USE" : "USE"; onClicked: Audio.setDefaultSource(modelData); function kbActivate() { Audio.setDefaultSource(modelData); } }
    }
  }

  Section { name: "INTERFACE" }
  SettingRow {
    label: "Interface sounds"
    hint: "A tick, a confirm and an error. Quiet during do not disturb."
    Toggle { checked: Settings.value("sound.ui"); onToggled: (c) => { Settings.set("sound.ui", c); if (c) Sounds.preview("confirm"); } }
  }
  SettingRow {
    label: "Hear them"
    Row {
      spacing: 8
      Button { text: "TICK"; onClicked: Sounds.preview("tick") }
      Button { text: "CONFIRM"; onClicked: Sounds.preview("confirm") }
      Button { text: "ERROR"; onClicked: Sounds.preview("error") }
    }
  }

  Section { name: "APPS"; note: Audio.streams.length ? "" : "NOTHING PLAYING" }
  Repeater {
    model: Audio.streams
    SettingRow {
      required property var modelData
      label: Audio.nodeName(modelData)      // app name only: tab titles can be private
      Vol { node: modelData }
    }
  }
}
