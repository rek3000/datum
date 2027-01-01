import QtQuick
import "../theme"

// Text button. primary: filled with ink, for the one main
// action of a surface (APPLY, KEEP, JOIN). Red is only for the armed second
// step of ConfirmButton.
Cell {
  property bool primary: false
  implicitHeight: Theme.controlM
  implicitWidth: Math.max(72, lineWidth + 24)
  kind: primary ? "inverse" : "outline"
  function kbActivate() { clicked(null); }
}
