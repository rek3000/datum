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
  property int panelWidth: 352
  // Opens a page of the Settings app.
  function settings(page) { close(); Run.cmd([Quickshell.env("HOME") + "/.local/bin/datum", "settings", page]); }
  default property alias content: body.data
  property real closedAt: 0

  // ---- keyboard ----
  // Every panel answers the keyboard. The two most useful keys
  // always show at the bottom; `?` shows the rest.
  // Other keys go to key(event); set event.accepted to take them.
  property var keyMap: []               // KeyLegend pairs, most useful first
  signal key(var event)
  property bool legend: false
  function handleKey(e) {
    if (Popup.key(e.key)) return;          // an open dropdown takes the keys
    if (e.key === Qt.Key_Escape) { close(); return; }
    if (e.text === "?") { legend = !legend; return; }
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
  onVisibleChanged: if (!visible) { closedAt = Date.now(); legend = false; opener = null; Popup.close(); }
  // shown, not visible: a panel fading out must not grab again.
  HyprlandFocusGrab {
    active: root.visible && root.shown
    windows: [root]
    onCleared: { root.closedAt = Date.now(); root.close(); }
  }

  color: "transparent"
  implicitWidth: panelWidth + 1     // spare column and row: a fractional scale
  implicitHeight: card.height + 1   // cuts the last ones, with the border

  Rectangle {
    id: card
    width: root.panelWidth
    height: Math.ceil(body.childrenRect.height) + 2 * pad + legendBox.height
    readonly property int pad: Theme.gapM
    color: Theme.paperRaised
    focus: true
    Keys.onPressed: (e) => root.handleKey(e)
    // Open: 220 ms fade, attached to the tab (no slide). Close: fade only.
    opacity: root.shown ? 1 : 0
    Behavior on opacity { Ease { duration: root.shown ? Theme.durDefault : Theme.durClose } }

    // A click beside the controls closes an open dropdown.
    MouseArea { anchors.fill: parent; enabled: !!Popup.current; onPressed: Popup.close() }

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
      readonly property var all: root.keyMap.concat([["Close", "Esc", () => root.close()]])
      // Three hints fit; with more, two and the More key.
      readonly property int first: all.length > 3 ? 2 : 3
      Rule { width: parent.width; faint: true }
      Item {
        width: parent.width; height: Theme.controlL
        KeyLegend { x: card.pad - 1; anchors.verticalCenter: parent.verticalCenter; pairs: legendBox.all.slice(0, legendBox.first) }
        KeyLegend {
          visible: legendBox.all.length > legendBox.first
          anchors.right: parent.right; anchors.rightMargin: card.pad - 1; anchors.verticalCenter: parent.verticalCenter
          pairs: [[root.legend ? "Less" : "More", "?", () => root.legend = !root.legend]]
        }
      }
      Flow {
        visible: root.legend && legendBox.all.length > legendBox.first
        x: card.pad - 1; width: parent.width - 2 * x
        bottomPadding: 10
        spacing: 12
        Repeater {
          model: legendBox.all.slice(legendBox.first)
          KeyLegend { required property var modelData; pairs: [modelData] }
        }
      }
    }
  }
}
