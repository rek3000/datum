import QtQuick
import "../theme"
import "../primitives"

// OSD card: caption, Doto value, tick ruler (mockups/components/05-notify, ruler).
Rectangle {
  id: box
  property string label: "Volume"
  property int value: 0               // < 0 shows "--"
  property bool muted: false
  implicitWidth: 300; implicitHeight: 74
  color: Theme.paperRaised
  border.width: Theme.hairline
  border.color: Theme.ink

  Item {
    x: 14; y: 12; width: parent.width - 28; height: 28
    Label { anchors.verticalCenter: parent.verticalCenter; text: label; tone: muted ? "signal" : "ink" }
    Text {
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      text: value < 0 ? "--" : value
      transform: Settle { value: box.value; distance: 6 }
      color: muted ? Theme.inkMuted : Theme.ink
      font.family: Theme.dots; font.pixelSize: 26
      renderType: Text.NativeRendering
    }
  }
  TickScale {
    x: 14; y: 46; width: parent.width - 28; height: 18
    value: Math.min(100, Math.max(0, parent.value))
    opacity: muted ? 0.35 : 1
  }
}
