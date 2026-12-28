import QtQuick
import Quickshell.Widgets
import "../theme"
import "../primitives"

// One setting: label and hint on the left, the control on the right, in a
// two-column grid. The control shows the state, so `value` is only shown
// as plain text when there is no control (read-only facts), and is added
// to the hint otherwise.
// Keyboard: the window moves `focused` with Tab; kbStep(d) and
// kbActivate() go to the first control in the row that has them.
Item {
  id: root
  property string label: ""
  property string hint: ""
  property string value: ""
  property bool dim: false
  property bool caps: true              // unused, kept for old pages
  property bool mono: false             // key combos, commands
  property int bars: -1                 // Wi-Fi signal 0..100 before the label
  property string icon: ""              // app icon path before the label
  property bool highlight: false        // search jumped here
  property bool focused: false          // keyboard focus
  property bool ring: true              // false when the page draws its own
  property string say: ""               // value for the status line, if the control's text is short
  default property alias control: slot.data
  readonly property real fade: dim ? 0.45 : 1     // not on the hint: it says why the row is off
  readonly property bool hasControl: slot.visibleChildren.length > 0
  readonly property bool focusable: visible && !dim && hasControl
  width: parent?.width ?? 0
  implicitHeight: Math.max(48, left.implicitHeight + 20, slot.childrenRect.height + 20)
  z: focused ? 3 : hover.hovered ? 2 : 0

  HoverHandler { id: hover; onHoveredChanged: if (hovered) Status.row = root }

  function find(item, fn) {
    for (const c of item.children) {
      if (!c.visible) continue;
      if (typeof c[fn] === "function") return c;
      const f = find(c, fn); if (f) return f;
    }
    return null;
  }
  function kbStep(d) { find(slot, "kbStep")?.kbStep(d); }
  function kbActivate() {
    const c = find(slot, "kbActivate");
    if (c) { c.kbActivate(); return; }
    find(slot, "forceActiveFocus")?.forceActiveFocus();
  }
  // What the control shows now: "5 MIN", "ON". For the status line.
  function shown() {
    const c = find(slot, "kbStep") ?? find(slot, "kbActivate");
    return say || (c?.shown ?? "");
  }

  Box {
    anchors.fill: parent; anchors.leftMargin: -12; anchors.rightMargin: -12
    color: root.highlight ? Theme.paperRaised : "transparent"
    line: root.focused && root.ring ? Theme.focusRing : root.highlight ? Theme.hairline : 0
    stroke: root.focused && root.ring ? Theme.signal : Theme.ink
  }
  Row {
    id: left
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width - (root.hasControl ? slot.width + 24 : valueText.implicitWidth > 0 ? Math.min(valueText.implicitWidth, parent.width / 2) + 24 : 0)
    spacing: 10
    Bars { visible: root.bars >= 0; opacity: root.fade; signal: root.bars; anchors.top: parent.top; anchors.topMargin: 4 }
    // Not asynchronous: see the icon in LauncherPanel.qml.
    IconImage { visible: root.icon !== ""; source: root.icon; implicitSize: 20; anchors.verticalCenter: parent.verticalCenter }
    Column {
      width: parent.width - (root.bars >= 0 ? 24 : 0) - (root.icon !== "" ? 30 : 0)
      spacing: 3
      Text {
        width: parent.width
        text: root.label
        elide: Text.ElideRight
        Tip { text: parent.truncated ? parent.text : "" }
        font.family: root.mono ? Theme.mono : Theme.sans
        font.pixelSize: root.mono ? Theme.sizeBody : Theme.sizeRow
        opacity: root.fade
        color: Theme.ink; renderType: Text.NativeRendering
      }
      Text {
        readonly property string full: [root.hint, root.hasControl ? root.value : ""].filter((s) => s).join(" · ")
        visible: full !== ""
        width: parent.width
        text: full
        wrapMode: Text.WordWrap
        font.family: Theme.sans; font.pixelSize: Theme.sizeHint
        color: Theme.inkMuted; renderType: Text.NativeRendering
      }
    }
  }
  Text {
    id: valueText
    opacity: root.fade
    visible: !root.hasControl
    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, parent.width / 2)
    horizontalAlignment: Text.AlignRight
    text: root.hasControl ? "" : root.value
    wrapMode: Text.WordWrap
    font.family: Theme.sans; font.pixelSize: Theme.sizeBody
    color: Theme.ink; renderType: Text.NativeRendering
  }
  Item {
    id: slot
    opacity: root.fade
    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width; height: childrenRect.height
  }
  MouseArea { anchors.fill: slot; visible: root.dim; hoverEnabled: true }   // no clicks while dimmed
  Rule { anchors.bottom: parent.bottom; width: parent.width; faint: true }
}
