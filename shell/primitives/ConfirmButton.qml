import QtQuick
import "../theme"

// Button for actions that cannot be undone: the first click arms it (red,
// "Confirm"), a second click within 3 s runs it.
Cell {
  id: root
  property string label: "Forget"
  property bool armed: false
  signal confirmed()
  text: armed ? "Confirm" : label
  implicitHeight: Theme.controlM
  implicitWidth: Math.max(72, lineWidth + 24)
  kind: armed ? "active" : "outline"
  onClicked: kbActivate()
  function kbActivate() { if (armed) { armed = false; confirmed(); } else { armed = true; disarm.restart(); } }
  Timer { id: disarm; interval: 3000; onTriggered: root.armed = false }
}
