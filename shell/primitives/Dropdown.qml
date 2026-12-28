import QtQuick
import "../theme"

// Pick one of many values, or of long names: the current value in a box with
// ▼. A click opens the list. In Settings the list floats in the window's layer
// (Popup.layer). inline: it opens in place and pushes the rest down, for bar
// panels, where a popup window has no room outside its card.
// Keyboard on a focused row: ← → pick the previous or next value at once;
// Space or Enter open the list, then ▲ ▼ move and Enter picks. Letters typed
// within 1 s jump to the first entry that starts with them.
Item {
  id: root
  property string text: options[index] ?? ""
  property int textWidth: 190
  property var options: []        // strings shown in the list
  property int index: -1          // current entry in options
  property bool inline: false
  property int rows: inline ? 7 : 11      // most entries in view; odd, so the current one is centred on whole rows
  signal step(int delta)
  signal picked(int index)
  readonly property string shown: text
  property bool open: false
  property int hot: -1            // highlighted entry while open
  readonly property int listHeight: Math.min(options.length, rows) * rowH + 4

  implicitWidth: textWidth
  readonly property int rowH: Theme.controlM
  implicitHeight: rowH + (open && inline ? listHeight - 1 : 0)

  function kbStep(d) { if (open) move(d); else step(d); }
  function kbActivate() { if (open) accept(); else open = true; }
  function move(d) { hot = Math.max(0, Math.min(options.length - 1, (hot < 0 ? index : hot) + d)); list.positionViewAtIndex(hot, ListView.Contain); }
  property string typed: ""       // letters of the word being typed
  Timer { id: word; interval: 1000; onTriggered: root.typed = "" }
  // Returns false when no entry starts with the word, or with c alone.
  function type(c) {
    for (const w of [typed + c, c]) {
      const i = options.findIndex((o) => o.toLowerCase().startsWith(w));
      if (i < 0) continue;
      hot = i; typed = w; word.restart();
      list.positionViewAtIndex(i, ListView.Contain);
      return true;
    }
    return false;
  }
  function accept() { const i = hot; open = false; if (i >= 0 && i !== index) picked(i); }

  onOpenChanged: {
    if (open) {
      if (Popup.current !== root) Popup.close();
      Popup.current = root;
      hot = index; typed = "";
      place();
      Qt.callLater(() => list.positionViewAtIndex(Math.max(0, root.index), ListView.Center));
    } else if (Popup.current === root) Popup.current = null;
  }
  onVisibleChanged: if (!visible) open = false
  Component.onDestruction: if (Popup.current === root) Popup.current = null
  function place() {
    menu.height = listHeight;
    if (inline) { menu.width = width; menu.x = 0; menu.y = rowH - 1; return; }
    const o = Popup.layer; if (!o) return;
    const p = root.mapToItem(o, 0, 0);
    menu.width = Math.max(root.width, 200);
    menu.x = p.x + root.width - menu.width;        // right edges line up
    menu.y = p.y + rowH + menu.height + 8 <= o.height ? p.y + rowH - 1 : Math.max(8, p.y - menu.height + 1);
  }

  Box {
    width: parent.width; height: root.rowH
    color: mouse.pressed ? Theme.ink : mouse.containsMouse && !root.open ? Theme.inkFaint : "transparent"
    line: root.open ? Theme.focusRing : Theme.hairline
    stroke: root.open ? Theme.signal : Theme.ink
    Tip { over: mouse; text: value.truncated && !root.open ? value.text : "" }
    Text {
      id: value
      x: 10; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter
      text: root.text
      elide: Text.ElideRight
      font.family: Theme.sans; font.pixelSize: Theme.sizeBody
      color: mouse.pressed ? Theme.paper : Theme.ink; renderType: Text.NativeRendering
    }
    Label { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: root.open ? "▲" : "▼"; size: Theme.sizeCaption; tone: mouse.pressed ? "paper" : root.open ? "signal" : "ink" }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; enabled: root.options.length > 0; cursorShape: Qt.PointingHandCursor; onPressed: Tips.dismiss(); onClicked: root.open = !root.open }
  }

  Box {
    id: menu
    parent: root.open && !root.inline && Popup.layer ? Popup.layer : root
    visible: root.open
    z: 2
    color: Theme.paper
    line: Theme.focusRing; stroke: Theme.signal
    ListView {
      id: list
      anchors.fill: parent; anchors.margins: 2; anchors.rightMargin: bar.needed ? 12 : 2
      clip: true
      model: root.options
      boundsBehavior: Flickable.StopAtBounds
      delegate: Rectangle {
        required property string modelData
        required property int index
        readonly property bool cur: index === root.index
        readonly property bool hot: index === root.hot
        width: list.width; height: root.rowH
        color: hot ? Theme.inkFaint : "transparent"
        Rectangle { visible: parent.cur; width: 3; height: parent.height; color: Theme.signal }
        Tip { side: true; over: rowHit; text: name.truncated ? name.text : "" }
        Text {
          id: name
          x: 12; width: parent.width - 24; height: parent.height; verticalAlignment: Text.AlignVCenter
          text: parent.modelData; elide: Text.ElideRight
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: parent.cur ? Font.Medium : Font.Normal
          color: Theme.ink; renderType: Text.NativeRendering
        }
        MouseArea { id: rowHit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: if (!root.typed) root.hot = index; onClicked: { root.hot = index; root.accept(); } }
      }
    }
    ScrollBar { id: bar; view: list; anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 4 } }
    // A touchpad moves the list with the fingers, a wheel notch moves it three
    // rows. It takes every wheel event, also at the end of the list: one that
    // passes through closes the list (SettingsWindow) or scrolls the page.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.NoButton
      onWheel: (w) => {
        Tips.dismiss();
        const a = w.angleDelta.y, notch = a % 120 === 0;      // a wheel also reports pixels, too few
        const by = notch || !w.pixelDelta.y ? a / 40 * root.rowH : w.pixelDelta.y;
        list.contentY = Math.max(0, Math.min(Math.max(0, list.contentHeight - list.height), list.contentY - by));
        w.accepted = true;
      }
    }
  }
}
