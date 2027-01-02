import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Card under a bar readout, a small step from the bar. The readout keeps a
// fill while it is open (BarContent, `opener`). No header: the readout is the
// title. Click outside or Esc closes it. Clicking the same readout again closes
// it too (the outside click already closed it, so toggle() ignores that click).
// Outside clicks come from a Hyprland focus grab, which works however the
// panel was opened (click, launcher or IPC). Qt's popup grab only works
// right after a click on the bar.
PopupWindow {
  id: root
  property string title: ""             // drawn as the micro callout on the card
  property string right: ""             // unused, kept for old panels
  // The readout this panel hangs from, while open.
  property Item opener: null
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
    Tips.dismiss();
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
    const win = item.Window.window, p = item.mapToItem(null, 0, 0);
    const W = win?.width ?? 1920, H = win?.screen?.height ?? 1080;
    if (Theme.barLeft) {
      const top = Math.max(Theme.gapS, Math.min(H - card.height - Theme.gapS, p.y + item.height / 2 - 40));
      anchor.rect.x = Theme.barWidth + Theme.gapXs - p.x;
      anchor.rect.y = top - p.y;
    } else {
      const left = Math.max(Theme.gapS, Math.min(W - panelWidth - Theme.gapS, Math.round(p.x + item.width / 2 - panelWidth / 2)));
      anchor.rect.x = left - p.x;
      anchor.rect.y = Theme.barHeight + Theme.gapXs - p.y;
    }
    opener = item;
    visible = true;
    shown = true;
  }
  // Close with a 140 ms fade (no slide), then unmap.
  function close() { if (!visible) return; Tips.dismiss(); shown = false; hideTimer.restart(); }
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

  Box {
    id: card
    width: root.panelWidth
    height: Math.ceil(body.childrenRect.height) + 2 * pad + legendBox.height + headHeight
    readonly property int pad: Theme.gapM
    readonly property int headHeight: root.title !== "" ? 22 : 0
    color: Theme.paperRaised; line: Theme.hairline
    focus: true
    Keys.onPressed: (e) => root.handleKey(e)
    // Open: 220 ms fade (no slide). Close: fade only.
    opacity: root.shown ? 1 : 0
    Behavior on opacity { Ease { duration: root.shown ? Theme.durDefault : Theme.durClose } }

    // Corner marks: the DATUM module frame on every floating card.
    Corners { anchors.fill: parent; anchors.margins: 4; pitch: 4; color: Theme.inkMuted; opacity: 0.75 }
    // A click beside the controls closes an open dropdown.
    MouseArea { anchors.fill: parent; enabled: !!Popup.current; onPressed: Popup.close() }

    // The module callout: what this card is, in micro-caps, with a leader to
    // the right edge of the card.
    Item {
      visible: root.title !== ""
      x: card.pad; y: card.pad
      width: parent.width - 2 * card.pad; height: 14
      Micro { id: name; text: root.title; tone: "ink"; dot: true; tint: Theme.inkMuted }
      Rule { anchors.verticalCenter: parent.verticalCenter; x: name.width + 10; width: Math.max(0, parent.width - x) }
    }

    Item {
      id: body
      x: card.pad; y: card.pad + card.headHeight
      width: parent.width - 2 * card.pad
    }
    // Key hints: the panel's two most useful keys always show; ? (or a
    // click on More) lists the rest.
    Column {
      id: legendBox
      anchors.bottom: parent.bottom
      width: parent.width
      readonly property var all: root.keyMap.concat([["Close", "Esc", () => root.close()]])
      // Three hints fit; with more, two and the More key.
      readonly property int first: all.length > 3 ? 2 : 3
      Item {
        width: parent.width; height: Theme.controlL
        KeyLegend { x: card.pad; anchors.verticalCenter: parent.verticalCenter; pairs: legendBox.all.slice(0, legendBox.first) }
        KeyLegend {
          visible: legendBox.all.length > legendBox.first
          anchors.right: parent.right; anchors.rightMargin: card.pad; anchors.verticalCenter: parent.verticalCenter
          pairs: [[root.legend ? "Less" : "More", "?", () => root.legend = !root.legend]]
        }
      }
      Flow {
        visible: root.legend && legendBox.all.length > legendBox.first
        x: card.pad; width: parent.width - 2 * x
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
