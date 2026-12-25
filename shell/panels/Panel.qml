import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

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

  // ---- keyboard ----
  // Every panel answers the keyboard. `?` shows its key legend at the bottom.
  // numeric: type a number (up to 3 digits), Enter sets the main value.
  // Other keys go to key(event); set event.accepted to take them.
  property var keyMap: []               // [[action, key], ...] for the legend
  property bool numeric: false
  signal number(int n)
  signal key(var event)
  property string typed: ""
  property bool legend: false
  function handleKey(e) {
    if (e.key === Qt.Key_Escape) { if (typed !== "") typed = ""; else close(); return; }
    if (e.text === "?") { legend = !legend; return; }
    if (numeric && e.text >= "0" && e.text <= "9" && e.text.length === 1) {
      typed = (typed + e.text).slice(-3); return;
    }
    if (numeric && typed !== "" && e.key === Qt.Key_Backspace) { typed = typed.slice(0, -1); return; }
    if (numeric && typed !== "" && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) {
      number(parseInt(typed)); typed = ""; Sounds.play("tick"); return;
    }
    e.accepted = false;
    key(e);
    if (e.accepted) Sounds.play("tick");
  }

  function openUnder(item) {
    hideTimer.stop();
    shown = false;
    anchor.item = item;
    // Under the readout in the top strip, beside it in the left column.
    anchor.rect.x = Theme.barLeft ? item.width + 7 : Math.round(item.width / 2 - panelWidth / 2);
    anchor.rect.y = Theme.barLeft ? 0 : item.height + 7;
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
  onVisibleChanged: if (!visible) { closedAt = Date.now(); typed = ""; legend = false; }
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
    height: head.height + body.childrenRect.height + 2 * Theme.gapS + 10 + 2 + (legendBox.visible ? legendBox.height : 0)
    color: Theme.paperRaised
    border.width: Theme.hairline
    border.color: Theme.ink
    focus: true
    Keys.onPressed: (e) => root.handleKey(e)
    // Open: 220 ms fade plus an 8 px slide down from the bar. Close: fade only.
    opacity: root.shown ? 1 : 0
    y: root.shown ? 0 : -Theme.slideOpen
    Behavior on opacity { Ease { duration: root.shown ? Theme.durDefault : Theme.durClose } }
    Behavior on y { enabled: root.shown; Ease { } }

    Item {
      id: head
      x: 1; y: 1; width: parent.width - 2; height: 28
      Label { x: 10; height: parent.height; text: "Panel / " + root.title; size: Theme.sizeCaption }
      Label { visible: root.typed === ""; anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; text: root.right; tone: "muted"; size: Theme.sizeCaption }
      // A typed number waits here for Enter.
      Label { visible: root.typed !== ""; anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; text: "Set " + root.typed + "_ ↵"; strong: true; size: Theme.sizeCaption }
      Rule { anchors.bottom: parent.bottom; width: parent.width }
    }
    Item {
      id: body
      x: 10; y: head.height + 1 + Theme.gapS + 2
      width: parent.width - 20
    }
    // Key legend, shown with `?`.
    Column {
      id: legendBox
      visible: root.legend
      anchors.bottom: parent.bottom; anchors.bottomMargin: 1
      x: 1; width: parent.width - 2
      Rule { width: parent.width }
      Flow {
        x: 10; width: parent.width - 20
        topPadding: 8; bottomPadding: 8
        spacing: 16
        Repeater {
          model: root.keyMap.concat(root.numeric ? [["Set", "0-9 ↵"]] : []).concat([["Close", "Esc"]])
          Row {
            required property var modelData
            Label { text: modelData[0] + " : "; size: Theme.sizeCaption; tone: "muted" }
            Label { text: modelData[1]; size: Theme.sizeCaption; strong: true }
          }
        }
      }
    }
  }
}
