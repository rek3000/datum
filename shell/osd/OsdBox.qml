import QtQuick
import "../theme"
import "../primitives"
import "../drawings"

// OSD card: a thin hero figure, the drawing of what changed (speaker or
// sun) and a tick ruler. Volume is the link channel; brightness stays ink.
Box {
  id: box
  property string label: "Volume"
  property string kind: "volume"      // "volume" | "brightness"
  property int value: 0               // < 0 shows "--"
  property bool muted: false
  implicitWidth: 352; implicitHeight: 104
  color: Theme.paperRaised; line: Theme.hairline
  Corners { anchors.fill: parent; anchors.margins: 4; pitch: 4; color: Theme.inkMuted; opacity: 0.75 }

  Figure {
    x: Theme.gapM; y: 8
    size: 44
    caption: box.label
    channel: box.kind === "volume" ? (box.muted ? Theme.inkMuted : Theme.link) : Theme.ink
    value: box.value < 0 ? "--" : box.value
    unit: box.value < 0 ? "" : "%"
  }
  Speaker {
    visible: box.kind === "volume"
    anchors.right: parent.right; anchors.rightMargin: Theme.gapM; y: 22
    level: box.value; muted: box.muted
  }
  Sun {
    visible: box.kind !== "volume"
    anchors.right: parent.right; anchors.rightMargin: Theme.gapM; y: 16
    width: 44; height: 44
    level: Math.max(0, box.value)
  }
  Meter {
    x: Theme.gapM; y: 76; width: parent.width - 2 * Theme.gapM; height: 14
    value: Math.min(100, Math.max(0, parent.value))
    tint: box.kind === "volume" ? Theme.link : Theme.ink
    opacity: muted ? 0.35 : 1
  }
}
