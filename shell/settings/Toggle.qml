import QtQuick
import "../theme"
import "../primitives"

// ON / OFF cell.
Cell {
  property bool checked: false
  signal toggled(bool checked)
  text: checked ? "ON" : "OFF"
  implicitWidth: 52
  kind: checked ? "inverse" : "outline"
  onClicked: toggled(!checked)
}
