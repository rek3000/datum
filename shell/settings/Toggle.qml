import QtQuick
import "../theme"
import "../primitives"

// OFF │ ON. The live side is filled with ink.
Segmented {
  id: root
  property bool checked: false
  signal toggled(bool checked)
  options: [{ label: "OFF", value: false }, { label: "ON", value: true }]
  current: checked
  onPicked: (v) => { if (v !== checked) toggled(v); }
  function kbActivate() { toggled(!checked); }
}
