import QtQuick
import "../theme"

// Pick one of 2 to 7 short values: joined cells in one outline, the current
// one filled with ink. fill: share the given width equally.
// ← → on the focused row move to the next option.
Rectangle {
  id: root
  property var options: []           // strings, or { label, value }
  property var current
  property bool fill: false
  signal picked(var value)
  readonly property var values: options.map((o) => o?.value ?? o)
  readonly property int at: values.findIndex((v) => v === current)
  readonly property string shown: at >= 0 ? String(options[at]?.label ?? options[at]) : ""
  implicitWidth: row.implicitWidth + 2
  implicitHeight: Theme.controlM
  color: "transparent"
  border.width: Theme.hairline; border.color: Theme.ink
  radius: Theme.radiusCell

  function kbStep(d) {
    if (!values.length) return;
    const i = Math.max(0, Math.min(values.length - 1, (at < 0 ? 0 : at + d)));
    if (i !== at) picked(values[i]);
  }
  function kbActivate() { kbStep(at >= values.length - 1 ? -values.length : 1); }

  Row {
    id: row
    x: 1; y: 1; height: parent.height - 2
    Repeater {
      model: root.options
      Item {
        id: opt
        required property var modelData
        required property int index
        readonly property bool on: index === root.at
        readonly property string text: String(modelData?.label ?? modelData)
        width: root.fill ? (root.width - 2) / root.options.length : Math.max(34, label.implicitWidth + 20); height: row.height
        Rectangle { anchors.fill: parent; color: opt.on || mouse.pressed ? Theme.ink : mouse.containsMouse ? Theme.inkFaint : "transparent" }
        Rectangle { visible: opt.index > 0; width: Theme.hairline; height: parent.height; color: Theme.ink; opacity: 0.35 }
        Label { id: label; anchors.centerIn: parent; text: opt.text; tone: opt.on || mouse.pressed ? "paper" : "ink" }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(root.values[opt.index]) }
      }
    }
  }
}
