import QtQuick
import "../theme"
import "../primitives"
import "../services"

// CPU and memory as fills, temperature as a marker. Values in Doto.
Column {
  id: root
  width: 360
  spacing: 0
  property bool live: true
  onLiveChanged: Stats.active = live
  Component.onCompleted: Stats.active = live
  Component.onDestruction: Stats.active = false

  component Row3: Item {
    property string key; property int value; property string mode: "fill"; property string unit: ""; property bool accent: false
    width: root.width; height: 34
    Label { anchors.bottom: parent.bottom; anchors.bottomMargin: 2; text: key; tone: "muted"; width: 52 }
    TickScale { x: 62; anchors.bottom: parent.bottom; width: root.width - 62 - 70; height: 18; value: parent.value; mode: parent.mode; accent: parent.accent }
    Text {
      anchors.right: parent.right; anchors.bottom: parent.bottom
      text: value + unit; color: Theme.ink
      font.family: Theme.dots; font.pixelSize: 24; font.weight: Font.Black
      renderType: Text.NativeRendering
    }
  }

  Item { width: parent.width; height: 18
    Label { text: "System" }
    Label { anchors.right: parent.right; text: Stats.kernel; tone: "muted" }
  }
  Item { width: 1; height: 8 }
  Rule { width: parent.width }
  Item { width: 1; height: 4 }
  Row3 { key: "CPU"; value: Stats.cpu }
  Row3 { key: "Mem"; value: Stats.mem }
  Row3 { key: "Temp"; value: Stats.temp; mode: "marker"; unit: "°"; accent: true }
}
