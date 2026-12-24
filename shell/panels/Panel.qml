import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../primitives"

// Card that drops under a bar readout: "PANEL / NAME" header, ink border.
// Click outside or Esc closes it. Clicking the same readout again closes it
// too (the outside click already closed it, so toggle() ignores that click).
// Outside clicks come from a Hyprland focus grab, which works however the
// panel was opened (click, launcher or IPC). Qt's popup grab only works
// right after a click on the bar.
PopupWindow {
  id: root
  property string title: ""
  property string right: ""
  property int panelWidth: 320
  default property alias content: body.data
  property real closedAt: 0

  function openUnder(item) {
    hideTimer.stop();
    shown = false;
    anchor.item = item;
    anchor.rect.x = Math.round(item.width / 2 - panelWidth / 2);
    anchor.rect.y = item.height + 7;
    visible = true;
    shown = true;
  }
  // Close with a 140 ms fade (no slide), then unmap.
  function close() { if (!visible) return; shown = false; hideTimer.restart(); }
  property bool shown: false
  Timer { id: hideTimer; interval: Theme.durClose; onTriggered: root.visible = false }
  function toggle(item) {
    if (visible) { close(); return; }
    if (Date.now() - closedAt < 250) return;   // this click caused the close
    openUnder(item);
  }
  onVisibleChanged: if (!visible) closedAt = Date.now()
  // shown, not visible: a panel fading out must not grab again.
  HyprlandFocusGrab {
    active: root.visible && root.shown
    windows: [root]
    onCleared: { root.closedAt = Date.now(); root.close(); }
  }

  color: "transparent"
  implicitWidth: panelWidth
  implicitHeight: card.height

  Rectangle {
    id: card
    width: parent.width
    height: head.height + body.childrenRect.height + 2 * Theme.gapS + 10 + 2
    color: Theme.paperRaised
    border.width: Theme.hairline
    border.color: Theme.ink
    focus: true
    Keys.onEscapePressed: root.close()
    // Open: 220 ms fade plus an 8 px slide down from the bar. Close: fade only.
    opacity: root.shown ? 1 : 0
    y: root.shown ? 0 : -Theme.slideOpen
    Behavior on opacity { NumberAnimation { duration: root.shown ? Theme.durDefault : Theme.durClose; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }
    Behavior on y { enabled: root.shown; NumberAnimation { duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized } }

    Item {
      id: head
      x: 1; y: 1; width: parent.width - 2; height: 28
      Label { x: 10; height: parent.height; text: "Panel / " + root.title; size: Theme.sizeCaption }
      Label { anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; text: root.right; tone: "muted"; size: Theme.sizeCaption }
      Rule { anchors.bottom: parent.bottom; width: parent.width }
    }
    Item {
      id: body
      x: 10; y: head.height + 1 + Theme.gapS + 2
      width: parent.width - 20
    }
  }
}
