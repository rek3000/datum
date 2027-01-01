import QtQuick
import Quickshell
import "../theme"

// Switch for a thing that is on or off and changes at once. On: lit track, knob
// right. Off: dark track, knob left. So the state never depends on color alone.
// Drawn in whole device pixels: the gap around the knob is equal on all sides.
Item {
  id: root
  property bool checked: false
  signal toggled(bool checked)
  readonly property string shown: checked ? "On" : "Off"      // status line
  function kbActivate() { if (enabled) toggled(!checked); }
  function kbStep(d) { if (enabled && checked !== d > 0) toggled(d > 0); }

  implicitWidth: 44; implicitHeight: 24
  opacity: enabled ? 1 : 0.45
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  function px(n) { return Math.round(n * k); }

  Rectangle {
    id: track
    width: root.px(44); height: root.px(24)
    scale: 1 / root.k; transformOrigin: Item.TopLeft
    color: root.checked ? Theme.ink : mouse.containsMouse ? Qt.tint(Theme.track, Theme.inkFaint) : Theme.track
    Rectangle {
      readonly property int gap: root.px(3)
      y: gap; height: track.height - 2 * gap; width: root.px(mouse.pressed ? 21 : 18)     // pressed: it leans over
      x: root.checked ? track.width - width - gap : gap
      color: root.checked ? Theme.paper : Theme.inkMuted
      Behavior on x { Ease { duration: Theme.durFast } }
    }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent; anchors.margins: -4
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.kbActivate()
  }
}
