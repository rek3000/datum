import QtQuick
import "../theme"
import "../primitives"

// Text button. Outlined by default; primary: ink filled, for the one main
// action of a surface (SAVE, KEEP, JOIN). Red is only for the armed second
// step of ConfirmButton.
Cell {
  property bool primary: false
  implicitHeight: 28
  implicitWidth: Math.max(72, text.length * 7.5 + 24)
  kind: primary ? "inverse" : "outline"
  function kbActivate() { clicked(null); }
}
