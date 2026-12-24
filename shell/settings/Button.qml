import QtQuick
import "../theme"
import "../primitives"

// Outlined text button. accent: the one red element of the window.
Cell {
  property bool accent: false
  implicitHeight: 26
  implicitWidth: Math.max(72, text.length * 7.5 + 24)
  kind: accent ? "active" : "outline"
  function kbActivate() { clicked(null); }
}
