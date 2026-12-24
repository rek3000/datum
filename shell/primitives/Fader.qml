import QtQuick
import "../theme"

// TickScale you can set: click or drag to a value, wheel nudges by 5.
TickScale {
  id: root
  signal moved(real value)
  property real maximum: 100
  live: mouse.pressed
  MouseArea {
    id: mouse
    anchors.fill: parent
    anchors.topMargin: -6; anchors.bottomMargin: -4
    cursorShape: Qt.PointingHandCursor
    function set(x) {
      const v = Math.round(Math.max(0, Math.min(1, x / root.width)) * root.maximum);
      root.liveValue = v * 100 / root.maximum;
      root.moved(v);
    }
    onPressed: (m) => set(m.x)
    onPositionChanged: (m) => { if (pressed) set(m.x); }
    onWheel: (w) => root.moved(Math.max(0, Math.min(root.maximum, root.value + (w.angleDelta.y > 0 ? 5 : -5))))
  }
}
