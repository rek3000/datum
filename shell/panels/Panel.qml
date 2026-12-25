import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Card that grows out of a bar readout: the bar draws the readout as an
// open tab (BarContent, `opener`), and the card hangs from the bar's edge
// with a gap in its border where the tab meets it, so tab and card read as
// one shape. No header: the readout is the title. Click outside or Esc
// closes it. Clicking the same readout again closes it
// too (the outside click already closed it, so toggle() ignores that click).
// Outside clicks come from a Hyprland focus grab, which works however the
// panel was opened (click, launcher or IPC). Qt's popup grab only works
// right after a click on the bar.
PopupWindow {
  id: root
  property string title: ""             // for IPC and tests; not drawn
  property string right: ""             // unused, kept for old panels
  // The readout this panel hangs from, while open (the bar draws its tab).
  property Item opener: null
  // The tab's span along the card's top (or left) edge, in card pixels.
  property real tabFrom: 0
  property real tabTo: 0
  // The same span in the bar window's coordinates, for the bar's tab.
  property rect tabWin: Qt.rect(0, 0, 0, 0)
  readonly property int tabPad: 8
  property int panelWidth: 320
  default property alias content: body.data
  property real closedAt: 0

  // ---- keyboard ----
  // Every panel answers the keyboard. The two most useful keys
  // always show at the bottom; `?` shows the rest.
  // numeric: type a number (up to 3 digits), Enter sets the main value.
  // Other keys go to key(event); set event.accepted to take them.
  property var keyMap: []               // KeyLegend pairs, most useful first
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
    // The card's edge sits on the bar's outer edge; it is centred on the
    // readout and kept on screen here, so the compositor never slides it
    // away from its tab.
    const win = item.Window.window, p = item.mapToItem(null, 0, 0);
    const W = win?.width ?? 1920, H = win?.screen?.height ?? 1080;
    if (Theme.barLeft) {
      const top = Math.max(Theme.gapS, Math.min(H - card.height - Theme.gapS, p.y + item.height / 2 - 40));
      anchor.rect.x = Theme.barWidth - p.x;
      anchor.rect.y = top - p.y;
      tabFrom = Math.max(0, p.y - top); tabTo = Math.min(card.height, p.y - top + item.height);
      tabWin = Qt.rect(0, top + tabFrom, Theme.barWidth, tabTo - tabFrom);
    } else {
      const left = Math.max(Theme.gapS, Math.min(W - panelWidth - Theme.gapS, Math.round(p.x + item.width / 2 - panelWidth / 2)));
      anchor.rect.x = left - p.x;
      anchor.rect.y = Theme.barHeight - p.y;
      // The tab never runs past the card's ends.
      tabFrom = Math.max(0, p.x - tabPad - left); tabTo = Math.min(panelWidth, p.x + item.width + tabPad - left);
      tabWin = Qt.rect(left + tabFrom, 0, tabTo - tabFrom, Theme.barHeight);
    }
    opener = item;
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
  onVisibleChanged: if (!visible) { closedAt = Date.now(); typed = ""; legend = false; opener = null; }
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
    height: body.childrenRect.height + 2 * pad + legendBox.height
    readonly property int pad: 14
    color: Theme.paperRaised
    focus: true
    Keys.onPressed: (e) => root.handleKey(e)
    // Open: 220 ms fade, attached to the tab (no slide). Close: fade only.
    opacity: root.shown ? 1 : 0
    Behavior on opacity { Ease { duration: root.shown ? Theme.durDefault : Theme.durClose } }

    // Border with a gap where the tab joins: the edge against the bar is
    // drawn in two parts, around the tab.
    readonly property bool side: Theme.barLeft
    Rectangle { visible: !card.side; width: Math.max(0, root.tabFrom); height: Theme.hairline; color: Theme.ink }
    Rectangle { visible: !card.side; x: Math.min(card.width, root.tabTo); width: Math.max(0, card.width - x); height: Theme.hairline; color: Theme.ink }
    Rectangle { visible: card.side; width: Theme.hairline; height: Math.max(0, root.tabFrom); color: Theme.ink }
    Rectangle { visible: card.side; y: Math.min(card.height, root.tabTo); width: Theme.hairline; height: Math.max(0, card.height - y); color: Theme.ink }
    Rectangle { visible: card.side; width: card.width; height: Theme.hairline; color: Theme.ink }
    Rectangle { visible: !card.side; width: Theme.hairline; height: card.height; color: Theme.ink }
    Rectangle { anchors.right: parent.right; width: Theme.hairline; height: card.height; color: Theme.ink }
    Rectangle { anchors.bottom: parent.bottom; width: card.width; height: Theme.hairline; color: Theme.ink }

    // A typed number waits for Enter in the top right corner.
    Label {
      visible: root.typed !== ""; z: 2
      anchors.right: parent.right; anchors.rightMargin: 10; y: 8
      text: "Set " + root.typed + "_ ↵"; strong: true; size: Theme.sizeCaption
    }
    Item {
      id: body
      x: card.pad; y: card.pad
      width: parent.width - 2 * card.pad
    }
    // Key hints: the panel's two most useful keys always show; ? (or a
    // click on More) lists the rest.
    Column {
      id: legendBox
      anchors.bottom: parent.bottom; anchors.bottomMargin: 1
      x: 1; width: parent.width - 2
      readonly property var all: root.keyMap.concat(root.numeric ? [["Set", ["0-9", "↵"]]] : []).concat([["Close", "Esc", () => root.close()]])
      Rule { width: parent.width; faint: true }
      Item {
        width: parent.width; height: 34
        KeyLegend { x: card.pad - 1; anchors.verticalCenter: parent.verticalCenter; pairs: legendBox.all.slice(0, 2) }
        KeyLegend {
          visible: legendBox.all.length > 2
          anchors.right: parent.right; anchors.rightMargin: card.pad - 1; anchors.verticalCenter: parent.verticalCenter
          pairs: [[root.legend ? "Less" : "More", "?", () => root.legend = !root.legend]]
        }
      }
      Flow {
        visible: root.legend && legendBox.all.length > 2
        x: card.pad - 1; width: parent.width - 2 * x
        bottomPadding: 10
        spacing: 12
        Repeater {
          model: legendBox.all.slice(2)
          KeyLegend { required property var modelData; pairs: [modelData] }
        }
      }
    }
  }
}
