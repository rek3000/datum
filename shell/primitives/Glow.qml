import QtQuick
import "../theme"

// Light around a lit thing, in dark mode only. Put it in the thing:
//   Rectangle { color: Theme.link; Glow { tint: Theme.link } }
// The shell draws without the GPU, so this is a small stretched image
// (scripts/glow.py), not a blur. tint is ink, signal or a data channel color.
BorderImage {
  property color tint: Theme.ink
  readonly property string name: Theme.glowOf(tint)
  z: -1
  visible: name !== "" && parent.width > 0
  anchors.fill: parent; anchors.margins: -20
  source: name ? Qt.resolvedUrl("../primitives/glow/" + name + ".png") : ""
  border { left: 26; right: 26; top: 26; bottom: 26 }
}
