import QtQuick
import Quickshell.Services.Pipewire
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Output and input devices, their volume, and each app that plays.
Page {
  id: root
  stub: [["VOLUME", Audio.ready ? Audio.volume + " %" : "…"], ["OUTPUT", Audio.muted ? "MUTED" : "ON"]]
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
      value: lv.vol; text: lv.vol; muted: lv.muted; accent: lv.accent
      onMoved: (v) => Audio.setVolume(lv.node, v)
      onNudged: (d) => Audio.setVolume(lv.node, Math.max(0, Math.min(100, lv.vol + d * 5)))
    }
    Cell { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 64; implicitHeight: 26; kind: lv.muted ? "inverse" : "outline"; text: lv.muted ? "MUTED" : "MUTE"; onClicked: Audio.toggleMute(lv.node)
      function kbActivate() { Audio.toggleMute(lv.node); } }
  }

  Section { name: "OUTPUT"; note: Audio.sinks.length + (Audio.sinks.length === 1 ? " DEVICE" : " DEVICES") }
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
      Cell { implicitWidth: 80; implicitHeight: 26; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "IN USE" : "USE"; onClicked: Audio.setDefault(modelData); function kbActivate() { Audio.setDefault(modelData); } }
    }
  }

  Section { name: "INPUT"; note: Audio.sources.length + (Audio.sources.length === 1 ? " DEVICE" : " DEVICES") }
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
      Cell { implicitWidth: 80; implicitHeight: 26; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "IN USE" : "USE"; onClicked: Audio.setDefaultSource(modelData); function kbActivate() { Audio.setDefaultSource(modelData); } }
    }
  }

  Section { name: "APPS"; note: Audio.streams.length ? Audio.streams.length + " PLAYING" : "NOTHING PLAYING" }
  Repeater {
    model: Audio.streams
    SettingRow {
      required property var modelData
      label: Audio.nodeName(modelData)      // app name only: tab titles can be private
      Vol { node: modelData }
    }
  }
}
