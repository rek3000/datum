import QtQuick
import "../theme"
import "../primitives"

// Dropdown: the current value in a box with ▼. A click opens the whole
// list under it (above it when there is no room). The list lives in the
// window's overlay, so it is never clipped and a click outside closes it.
// Keyboard on the focused row: ← → pick the previous or next value at
// once; Space or Enter open the list, then ▲ ▼ move and Enter picks.
// (Named Stepper for the pages that used the old ◀ ▶ control.)
Rectangle {
  id: root
  property string text: ""
  property int textWidth: 190
  property var options: []        // strings shown in the list
  property int index: -1          // current entry in options
  signal step(int delta)
  signal picked(int index)
  readonly property string shown: text
  property bool open: false
  property int hot: -1            // highlighted entry while open

  implicitWidth: textWidth
  implicitHeight: 28
  color: mouse.containsMouse && !open ? Theme.inkFaint : "transparent"
  border.width: open ? Theme.focusRing : Theme.hairline
  border.color: open ? Theme.signal : Theme.ink
  radius: Theme.radiusCell

  function kbStep(d) { if (open) move(d); else step(d); }
  function kbActivate() { if (open) accept(); else open = true; }
  function move(d) { hot = Math.max(0, Math.min(options.length - 1, (hot < 0 ? index : hot) + d)); list.positionViewAtIndex(hot, ListView.Contain); }
  function accept() { const i = hot; open = false; if (i >= 0 && i !== index) picked(i); }

  onOpenChanged: {
    if (open) {
      if (Status.popup && Status.popup !== root) Status.popup.open = false;
      Status.popup = root;
      hot = index;
      place();
      Qt.callLater(() => list.positionViewAtIndex(Math.max(0, root.index), ListView.Center));
    } else if (Status.popup === root) Status.popup = null;
  }
  Component.onDestruction: if (Status.popup === root) Status.popup = null
  function place() {
    const o = Status.overlay; if (!o) return;
    const p = root.mapToItem(o, 0, 0);
    const h = Math.min(options.length * 28, 28 * 10) + 2;
    menu.width = Math.max(root.width, 200);
    menu.x = p.x + root.width - menu.width;        // right edges line up
    menu.height = h;
    menu.y = p.y + root.height + h + 8 <= o.height ? p.y + root.height - 1 : Math.max(8, p.y - h + 1);
  }

  Text {
    x: 10; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter
    text: root.text
    elide: Text.ElideRight
    font.family: Theme.sans; font.pixelSize: Theme.sizeBody
    color: Theme.ink; renderType: Text.NativeRendering
  }
  Label { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: root.open ? "▲" : "▼"; size: 9; tone: root.open ? "signal" : "ink" }
  MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; enabled: root.options.length > 0; cursorShape: Qt.PointingHandCursor; onClicked: root.open = !root.open }

  Rectangle {
    id: menu
    parent: root.open ? Status.overlay : root
    visible: root.open
    z: 2
    color: Theme.paper
    border.width: Theme.focusRing; border.color: Theme.signal
    ListView {
      id: list
      anchors.fill: parent; anchors.margins: 2
      clip: true
      model: root.options
      boundsBehavior: Flickable.StopAtBounds
      delegate: Rectangle {
        required property string modelData
        required property int index
        readonly property bool cur: index === root.index
        readonly property bool hot: index === root.hot
        width: list.width; height: 28
        color: hot ? Theme.inkFaint : "transparent"
        Rectangle { visible: parent.cur; width: 3; height: parent.height; color: Theme.signal }
        Text {
          x: 12; width: parent.width - 24; height: parent.height; verticalAlignment: Text.AlignVCenter
          text: parent.modelData; elide: Text.ElideRight
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: parent.cur ? Font.Medium : Font.Normal
          color: Theme.ink; renderType: Text.NativeRendering
        }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: root.hot = index; onClicked: { root.hot = index; root.accept(); } }
      }
    }
  }
}
