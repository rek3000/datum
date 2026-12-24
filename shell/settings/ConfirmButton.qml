import QtQuick
import "../theme"
import "../primitives"

// Button for actions that cannot be undone: the first click arms it (red,
// "CONFIRM"), a second click within 3 s runs it.
Cell {
  id: root
  property string label: "FORGET"
  property bool armed: false
  signal confirmed()
  text: armed ? "CONFIRM" : label
  implicitHeight: 26
  implicitWidth: Math.max(72, text.length * 7.5 + 24)
  kind: armed ? "active" : "outline"
  onClicked: kbActivate()
  function kbActivate() { if (armed) { armed = false; confirmed(); } else { armed = true; disarm.restart(); } }
  Timer { id: disarm; interval: 3000; onTriggered: root.armed = false }
}
