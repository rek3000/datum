import QtQuick
import Quickshell.Services.Pipewire
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Output and input devices, their volume, and each app that plays.
Page {
  id: root
  component Level: Row {
    id: lv
    property var node
    readonly property int vol: Math.round((node?.audio?.volume ?? 0) * 100)
    readonly property bool muted: node?.audio?.muted ?? false
    spacing: 12
    Fader { width: 260; anchors.verticalCenter: parent.verticalCenter; value: lv.vol; accent: false; onMoved: (v) => Audio.setVolume(lv.node, v) }
    Label { width: 32; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: lv.vol; tone: lv.muted ? "muted" : "ink" }
    Cell { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 64; kind: lv.muted ? "inverse" : "outline"; text: lv.muted ? "MUTED" : "MUTE"; onClicked: Audio.toggleMute(lv.node) }
  }

  Section { tag: "A"; name: "OUTPUT"; note: Audio.sinks.length + " DEVICES" }
  SettingRow {
    label: "Volume"
    value: Audio.name
    Level { node: Audio.sink }
  }
  Repeater {
    model: Audio.sinks
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.sink
      label: Audio.nodeName(modelData)
      value: isDefault ? "IN USE" : ""
      Cell { implicitWidth: 80; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "DEFAULT" : "USE"; onClicked: Audio.setDefault(modelData) }
    }
  }

  Section { tag: "B"; name: "INPUT"; note: Audio.sources.length + " DEVICES" }
  SettingRow {
    label: "Volume"
    value: Audio.nodeName(Audio.source)
    Level { node: Audio.source }
  }
  Repeater {
    model: Audio.sources
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.source
      label: Audio.nodeName(modelData)
      value: isDefault ? "IN USE" : ""
      Cell { implicitWidth: 80; kind: dev.isDefault ? "inverse" : "outline"; text: dev.isDefault ? "DEFAULT" : "USE"; onClicked: Audio.setDefaultSource(modelData) }
    }
  }

  Section { tag: "C"; name: "APPS"; note: Audio.streams.length ? Audio.streams.length + " PLAYING" : "NOTHING PLAYING" }
  Repeater {
    model: Audio.streams
    SettingRow {
      required property var modelData
      label: Audio.nodeName(modelData)      // app name only: tab titles can be private
      Level { node: modelData }
    }
  }
}
