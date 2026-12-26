import QtQuick
import "../theme"

// Switch for a thing that is on or off and changes at once. On: ink track,
// knob right, the I mark. Off: open track, hollow knob left, the O mark (the
// marks on a real power switch). So the state never depends on color alone.
Rectangle {
  id: root
  property bool checked: false
  signal toggled(bool checked)
  readonly property string shown: checked ? "On" : "Off"      // status line
  function kbActivate() { if (enabled) toggled(!checked); }
  function kbStep(d) { if (enabled && checked !== d > 0) toggled(d > 0); }

  implicitWidth: 44; implicitHeight: 24
  radius: Theme.radiusCell
  color: checked ? Theme.ink : mouse.containsMouse ? Theme.inkFaint : "transparent"
  border.width: Theme.hairline; border.color: Theme.ink
  opacity: enabled ? 1 : 0.45

  Rectangle {   // I
    visible: root.checked
    x: 11; anchors.verticalCenter: parent.verticalCenter
    width: 2; height: 8; color: Theme.paper
  }
  Rectangle {   // O
    visible: !root.checked
    x: root.width - 16; anchors.verticalCenter: parent.verticalCenter
    width: 8; height: 8; radius: 4
    color: "transparent"; border.width: Theme.hairline; border.color: Theme.inkMuted
  }
  Rectangle {
    id: knob
    readonly property int grow: mouse.pressed ? 3 : 0         // pressed: it leans over
    y: 3; height: root.height - 6; width: 18 + grow
    x: root.checked ? root.width - width - 3 : 3
    radius: 1
    color: root.checked || mouse.pressed ? (root.checked ? Theme.paper : Theme.ink) : "transparent"
    border.width: root.checked ? 0 : Theme.hairline; border.color: Theme.ink
    Behavior on x { Ease { duration: Theme.durFast } }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent; anchors.margins: -4
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.kbActivate()
  }
}
