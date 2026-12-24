import QtQuick
import "../theme"

// TickScale you can set: click or drag to a value, wheel nudges by 5.
TickScale {
  id: root
  signal moved(real value)
  property real maximum: 100
  MouseArea {
    anchors.fill: parent
    anchors.topMargin: -6; anchors.bottomMargin: -4
    cursorShape: Qt.PointingHandCursor
    function set(x) { root.moved(Math.round(Math.max(0, Math.min(1, x / root.width)) * root.maximum)); }
    onPressed: (m) => set(m.x)
    onPositionChanged: (m) => { if (pressed) set(m.x); }
    onWheel: (w) => root.moved(Math.max(0, Math.min(root.maximum, root.value + (w.angleDelta.y > 0 ? 5 : -5))))
  }
}
