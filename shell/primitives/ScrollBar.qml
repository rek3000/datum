import QtQuick
import "../theme"

// Scroll bar for a Flickable or ListView: faint track, ink thumb. Shows only
// when there is more than fits. Click the track to jump, drag the thumb.
Rectangle {
  id: root
  property Flickable view: null
  readonly property real span: view ? Math.max(0, view.contentHeight - view.height) : 0
  readonly property bool needed: span > 1
  visible: needed
  width: 6
  color: Theme.inkFaint
  function to(y) { view.contentY = view.originY + Math.round(Math.max(0, Math.min(span, y))); }
  Rectangle {
    id: thumb
    width: parent.width
    height: Math.max(24, root.height * (root.view?.height ?? 0) / Math.max(1, root.view?.contentHeight ?? 1))
    y: (root.height - height) * Math.max(0, Math.min(1, ((root.view?.contentY ?? 0) - (root.view?.originY ?? 0)) / Math.max(1, root.span)))
    color: drag.containsMouse || drag.pressed ? Theme.ink : Theme.inkMuted
  }
  MouseArea {
    id: drag
    anchors.fill: parent; anchors.leftMargin: -4; anchors.rightMargin: -2      // easier to hit
    hoverEnabled: true; preventStealing: true
    property real grab: 0
    function move(y) { root.to((y - grab) / Math.max(1, root.height - thumb.height) * root.span); }
    onPressed: (m) => {
      grab = m.y >= thumb.y && m.y <= thumb.y + thumb.height ? m.y - thumb.y : thumb.height / 2;
      move(m.y);
    }
    onPositionChanged: (m) => { if (pressed) move(m.y); }
  }
}
