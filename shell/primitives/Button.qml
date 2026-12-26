import QtQuick
import "../theme"

// Text button. Outlined by default; primary: ink filled, for the one main
// action of a surface (APPLY, KEEP, JOIN). Red is only for the armed second
// step of ConfirmButton.
Cell {
  property bool primary: false
  implicitHeight: 28
  implicitWidth: Math.max(72, text.length * 7.5 + 24 + (key ? key.length * 7 + 18 : 0))
  kind: primary ? "inverse" : "outline"
  function kbActivate() { clicked(null); }
}
