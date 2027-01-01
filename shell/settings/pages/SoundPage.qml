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
  hero: Audio.ready ? heroC : null
  PwObjectTracker { objects: Audio.streams }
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
    property var nodes: [node]
    property bool accent: false
    readonly property int vol: Math.round((node?.audio?.volume ?? 0) * 100)
    readonly property bool muted: node?.audio?.muted ?? false
    spacing: 12
    Level {
      anchors.verticalCenter: parent.verticalCenter
      faderWidth: 200
      value: lv.vol; text: lv.vol; muted: lv.muted; accent: lv.accent; tint: Theme.link
      onMoved: (v) => lv.nodes.forEach((n) => Audio.setVolume(n, v))
      onNudged: (d) => lv.nodes.forEach((n) => Audio.setVolume(n, Math.max(0, Math.min(100, lv.vol + d * 5))))
    }
    // On: you hear it (or it hears you).
    Toggle { anchors.verticalCenter: parent.verticalCenter; checked: !lv.muted; onToggled: Audio.toggleAll(lv.nodes) }
  }

  Section { name: "OUTPUT" }
  SettingRow {
    label: "Volume"
    Vol { node: Audio.sink; accent: true }
  }
  Repeater {
    model: Audio.sinks
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.sink
      label: Audio.nodeName(modelData)
      value: dev.isDefault ? "In use" : ""
      Button { visible: !dev.isDefault; text: "USE"; onClicked: Audio.setDefault(modelData) }
    }
  }

  Section { name: "INPUT" }
  SettingRow {
    label: "Volume"
    Vol { node: Audio.source }
  }
  Repeater {
    model: Audio.sources
    SettingRow {
      id: dev
      required property var modelData
      readonly property bool isDefault: modelData === Audio.source
      label: Audio.nodeName(modelData)
      value: dev.isDefault ? "In use" : ""
      Button { visible: !dev.isDefault; text: "USE"; onClicked: Audio.setDefaultSource(modelData) }
    }
  }

  Section { name: "INTERFACE" }
  SettingRow {
    label: "Interface sounds"
    hint: "A tick, a confirm and an error. Quiet during do not disturb."
    Toggle { checked: Settings.value("sound.ui"); onToggled: (c) => { Settings.set("sound.ui", c); if (c) Sounds.preview("confirm"); } }
  }
  SettingRow {
    label: "Play a sound"
    Row {
      spacing: 8
      Button { text: "TICK"; onClicked: Sounds.preview("tick") }
      Button { text: "CONFIRM"; onClicked: Sounds.preview("confirm") }
      Button { text: "ERROR"; onClicked: Sounds.preview("error") }
    }
  }

  Section { name: "APPS" }
  SettingRow { visible: !Audio.streams.length; label: "Nothing is playing" }
  Repeater {
    model: Audio.apps
    SettingRow {
      required property var modelData
      label: modelData.name      // app name only: tab titles can be private
      Vol { node: modelData.nodes[0]; nodes: modelData.nodes }
    }
  }
}
