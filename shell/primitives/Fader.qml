import QtQuick
import "../theme"

// TickScale you can set: click or drag to a value, wheel nudges by 5.
TickScale {
  id: root
  signal moved(real value)
  property real maximum: 100
  property bool wheel: true      // false in a scrolling page: the wheel scrolls it
  // Keep drawing the pointer's value after release (and after a wheel
  // step) until the service echoes it back, so the bar never jumps back
  // to the old value while a slow device (DDC/CI) catches up.
  live: mouse.pressed || hold.running
  Timer { id: hold; interval: 2500 }
  onValueChanged: if (hold.running && !mouse.pressed && Math.abs(value - liveValue) < 1.5) hold.stop()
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
    onReleased: hold.restart()
    onWheel: (w) => {
      if (!root.wheel) { w.accepted = false; return; }
      const base = hold.running ? root.liveValue * root.maximum / 100 : root.value * root.maximum / 100;
      const v = Math.max(0, Math.min(root.maximum, Math.round(base) + (w.angleDelta.y > 0 ? 5 : -5)));
      root.liveValue = v * 100 / root.maximum; hold.restart();
      root.moved(v);
    }
  }
}
