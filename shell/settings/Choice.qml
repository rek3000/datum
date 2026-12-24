import QtQuick
import "../theme"
import "../primitives"

// Row of outlined cells; the current one is filled with ink.
Row {
  id: root
  property var options: []           // strings, or { label, value }
  property var current
  signal picked(var value)
  spacing: 4
  Repeater {
    model: root.options
    Cell {
      required property var modelData
      readonly property var v: modelData?.value ?? modelData
      text: modelData?.label ?? modelData
      implicitWidth: Math.max(44, implicitHeight + 24, contentWidth + 16)
      readonly property real contentWidth: (modelData?.label ?? String(modelData)).length * 7.5
      kind: v === root.current ? "inverse" : "outline"
      onClicked: root.picked(v)
    }
  }
}
