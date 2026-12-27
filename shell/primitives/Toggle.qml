import QtQuick
import Quickshell
import "../theme"

// Switch for a thing that is on or off and changes at once. On: ink track,
// knob right, the I mark. Off: open track, hollow knob left, the O mark (the
// marks on a real power switch). So the state never depends on color alone.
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
    readonly property int line: Math.max(1, root.px(1))
    width: root.px(44); height: root.px(24)
    scale: 1 / root.k; transformOrigin: Item.TopLeft
    color: root.checked ? Theme.ink : mouse.containsMouse ? Theme.inkFaint : "transparent"
    border.width: line; border.color: Theme.ink
    Rectangle {   // I
      visible: root.checked
      width: root.px(2); height: root.px(8); color: Theme.paper
      x: root.px(11); y: Math.round((track.height - height) / 2)
    }
    Rectangle {   // O
      visible: !root.checked
      width: root.px(8); height: width; radius: width / 2
      x: track.width - root.px(16); y: Math.round((track.height - height) / 2)
      color: "transparent"; border.width: track.line; border.color: Theme.inkMuted
    }
    Rectangle {
      id: knob
      readonly property int gap: root.px(3)
      y: gap; height: track.height - 2 * gap; width: root.px(mouse.pressed ? 21 : 18)     // pressed: it leans over
      x: root.checked ? track.width - width - gap : gap
      color: root.checked ? Theme.paper : mouse.pressed ? Theme.ink : "transparent"
      border.width: root.checked ? 0 : track.line; border.color: Theme.ink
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
