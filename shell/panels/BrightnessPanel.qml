import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Brightness per screen and the night filter.
// Laptop panel: backlight. External monitors: DDC/CI (slower, ~1 s to apply).
Panel {
  id: root
  numeric: true
  onNumber: (n) => Brightness.setPrimary(n)
  keyMap: [["Night", "N"], ["Display", "D"]]
  onKey: (e) => {
    if (e.key === Qt.Key_N) { Night.enabled = !Night.enabled; e.accepted = true; }
    else if (e.key === Qt.Key_D) { close(); Ui.openPanel("display"); e.accepted = true; }
  }
  title: "Brightness"
  right: Night.active ? "Night " + Night.temperature + " K" : ""
  onVisibleChanged: if (visible) { Brightness.refresh(); Displays.refresh(); }

  component Strip: Column {
    id: strip
    property string name
    property string note
    property int value
    property bool hero: false           // the figure above already shows the number
    signal moved(int v)
    width: parent.width
    spacing: 4
    bottomPadding: 12
    Item {
      width: parent.width; height: 18
      Label { anchors.verticalCenter: parent.verticalCenter; text: strip.name }
      Label { anchors.verticalCenter: parent.verticalCenter; x: nameW.width + 10; text: strip.note; tone: "muted"; size: Theme.sizeCaption
              Label { id: nameW; visible: false; text: strip.name } }
      Text {
        visible: !strip.hero
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: strip.value < 0 ? "--" : strip.value; color: Theme.ink
        transform: Settle { value: strip.value }
        font.family: Theme.dots; font.pixelSize: Theme.sizeReadout; font.weight: Font.Black
        renderType: Text.NativeRendering
      }
    }
    Fader { width: parent.width; value: Math.max(0, strip.value); accent: false; onMoved: (v) => strip.moved(v) }
  }

  Column {
    width: parent.width
    // The main screen's brightness as a hero, with a sun whose rays follow it.
    Item {
      visible: Brightness.primaryValue >= 0
      width: parent.width; height: visible ? bri.height + 6 : 0
      Figure { id: bri; caption: "Brightness"; value: Brightness.primaryValue; unit: "%" }
      Sun { anchors.right: parent.right; anchors.bottom: bri.bottom; anchors.bottomMargin: 4; level: Brightness.primaryValue; night: Night.active }
    }
    // One strip per enabled screen that we can control.
    Repeater {
      model: Displays.monitors.filter((m) => !m.disabled)
      Strip {
        required property var modelData
        readonly property bool laptop: modelData.name.startsWith("eDP")
        readonly property var ddc: Brightness.external[modelData.name]
        visible: laptop ? Brightness.percent >= 0 : !!ddc
        name: modelData.name
        hero: modelData.name === (Screens.primary?.name ?? "")
        note: laptop ? "Backlight" : ddc?.soft ? "Software" : "DDC/CI"
        value: laptop ? Brightness.percent : (ddc?.value ?? -1)
        onMoved: (v) => laptop ? Brightness.set(v) : Brightness.setExternal(modelData.name, v)
      }
    }
    Label {
      visible: Displays.monitors.some((m) => !m.disabled && !m.name.startsWith("eDP") && !Brightness.external[m.name]) && Brightness.ddcReady
      text: "Some screens do not answer DDC/CI"; tone: "faint"; size: Theme.sizeCaption
      bottomPadding: 8
    }

    Rule { width: parent.width }
    Item { width: 1; height: 8 }

    // Night filter
    Item {
      width: parent.width; height: 22
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Night filter" }
      Cell {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 18
        text: Night.enabled ? "ON" : "OFF"
        kind: Night.enabled ? "inverse" : "outline"
        onClicked: Night.enabled = !Night.enabled
      }
    }
    Item {
      width: parent.width; height: 22
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Schedule " + Night.from + "–" + Night.to; tone: "muted" }
      Cell {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 18
        text: Night.scheduled ? "ON" : "OFF"
        kind: Night.scheduled ? "inverse" : "outline"
        onClicked: Night.scheduled = !Night.scheduled
      }
    }
    Item { width: 1; height: 6 }
    Item {
      width: parent.width; height: 18
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Warmth"; tone: "muted" }
      Text {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: Night.temperature + " K"; color: Theme.ink
        font.family: Theme.mono; font.pixelSize: Theme.sizeLabel
        renderType: Text.NativeRendering
      }
    }
    // Left is warm (2500 K), right is neutral (6500 K). Marker, the one red.
    Fader {
      width: parent.width
      mode: "marker"
      value: (Night.temperature - 2500) / 40
      onMoved: (v) => Night.temperature = Math.round((2500 + v * 40) / 100) * 100
    }
    Item { width: 1; height: 12 }
    Rule { width: parent.width; faint: true }
    Item {
      width: parent.width; height: 26
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: "Display settings ▸"
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { root.close(); Ui.openPanel("display"); } }
      }
    }
  }
}
