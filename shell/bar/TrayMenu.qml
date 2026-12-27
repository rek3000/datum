import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"
import "../primitives"

// An app's tray menu drawn as a DATUM menu list (mockups/components/02, E).
// Submenus open in place with a "◀ Back" row, like the System 7 menus folded
// into one column. Keyboard: ▲ ▼ move, ↵ or → open, ← back, Esc closes.
PopupWindow {
  id: root
  property var trayItem: null
  // One opener per open level, last is shown. A submenu's entry belongs to
  // its parent menu, which is unloaded when nothing holds it open. So every
  // level keeps its own opener until Back or close.
  property var stack: []
  readonly property var opener: stack.length ? stack[stack.length - 1] : null
  readonly property var entries: opener ? opener.children.values : []
  Component { id: level; QsMenuOpener {} }
  // Cut the stack to n levels, deepest first.
  function cut(n) {
    const gone = stack.slice(n).reverse();
    stack = stack.slice(0, n);
    current = -1;
    for (const o of gone) o.destroy();
  }
  property int current: -1

  function openFor(item, anchorItem) {
    cut(0);
    trayItem = item;
    stack = [level.createObject(root, { menu: item.menu })];
    anchor.item = anchorItem;
    anchor.rect.x = Theme.barLeft ? anchorItem.width + 6 : 0;
    anchor.rect.y = Theme.barLeft ? 0 : anchorItem.height + 6;
    visible = true;
  }
  function close() { visible = false; }
  function enter(entry) {
    if (!entry || entry.isSeparator || !entry.enabled) return;
    if (entry.hasChildren) { stack = stack.concat([level.createObject(root, { menu: entry })]); current = -1; return; }
    entry.triggered();
    close();
  }
  function back() { if (stack.length > 1) cut(stack.length - 1); }
  function step(d) {
    const list = entries;
    for (let n = 0, i = current; n < list.length; n++) {
      i = (i + d + list.length) % list.length;
      if (!list[i].isSeparator && list[i].enabled) { current = i; return; }
    }
  }
  // "&Quit" and "_Quit" are mnemonic markers in Qt and GTK menus.
  function clean(t) { return (t || "").replace(/&&/g, "\u0001").replace(/[&_](?=\w)/g, "").replace(/\u0001/g, "&"); }

  // Close on any click outside (Hyprland focus grab; Qt's popup grab is
  // dropped when another window maps).
  // The grab starts a frame after the popup maps: a grab asked for before
  // the surface exists is dropped, and the menu then ignores outside clicks.
  property bool grabbing: false
  Timer { id: grabLater; interval: 50; onTriggered: root.grabbing = root.visible }
  HyprlandFocusGrab { active: root.grabbing; windows: [root]; onCleared: root.close() }
  color: "transparent"
  implicitWidth: 321
  implicitHeight: box.height + 1     // spare column and row, see Panel.qml
  onVisibleChanged: {
    if (visible) grabLater.restart();
    else { grabbing = false; cut(0); trayItem = null; }
  }

  Rectangle {
    id: box
    width: 320
    height: col.implicitHeight + 2
    color: Theme.paperRaised
    border.width: Theme.hairline
    border.color: Theme.ink
    focus: true
    Keys.onUpPressed: root.step(-1)
    Keys.onDownPressed: root.step(1)
    Keys.onReturnPressed: root.enter(root.entries[root.current])
    Keys.onEnterPressed: root.enter(root.entries[root.current])
    Keys.onRightPressed: { const e = root.entries[root.current]; if (e?.hasChildren) root.enter(e); }
    Keys.onLeftPressed: root.back()
    Keys.onEscapePressed: root.stack.length > 1 ? root.back() : root.close()

    Column {
      id: col
      x: 1; y: 1; width: parent.width - 2

      // Header: app name, or Back inside a submenu.
      Rectangle {
        width: parent.width; height: 30
        color: backHover.containsMouse && root.stack.length > 1 ? Theme.inkFaint : "transparent"
        Label {
          x: 12; height: parent.height
          text: root.stack.length > 1 ? "◀  " + root.clean(root.opener?.menu?.text) : (root.trayItem?.tooltipTitle || root.trayItem?.title || root.trayItem?.id || "")
          strong: true
          width: parent.width - 24; elide: Text.ElideRight
        }
        MouseArea { id: backHover; anchors.fill: parent; hoverEnabled: true; onClicked: root.back() }
        Rule { anchors.bottom: parent.bottom; width: parent.width }
      }
      Item { width: 1; height: 4 }

      Repeater {
        model: root.opener?.children ?? null
        Item {
          id: row
          required property var modelData
          required property int index
          readonly property bool sep: modelData.isSeparator
          readonly property bool on: index === root.current
          width: col.width
          height: sep ? 9 : 26

          Rule { visible: row.sep; faint: true; width: parent.width - 16; x: 8; anchors.verticalCenter: parent.verticalCenter }

          Rectangle {
            visible: !row.sep
            anchors.fill: parent
            color: row.on ? Theme.ink : "transparent"
            // ▶ cursor, or the check / radio state
            Label {
              x: 0; width: 24; height: parent.height
              horizontalAlignment: Text.AlignHCenter
              size: Theme.sizeCaption
              tone: row.on ? "paper" : "ink"
              text: row.on ? "▶"
                  : row.modelData.buttonType === QsMenuButtonType.CheckBox ? (row.modelData.checkState === Qt.Checked ? "■" : "□")
                  : row.modelData.buttonType === QsMenuButtonType.RadioButton ? (row.modelData.checkState === Qt.Checked ? "●" : "○")
                  : ""
            }
            Label {
              x: 24; width: parent.width - 24 - 28; height: parent.height
              elide: Text.ElideRight
              text: root.clean(row.modelData.text)
              tone: row.on ? "paper" : row.modelData.enabled ? "ink" : "muted"
            }
            Label {
              visible: row.modelData.hasChildren
              anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height
              text: "▸"; tone: row.on ? "paper" : "muted"
            }
            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              enabled: row.modelData.enabled
              cursorShape: Qt.PointingHandCursor
              onEntered: root.current = row.index
              onClicked: root.enter(row.modelData)
            }
          }
        }
      }
      Item { width: 1; height: 4 }
    }
  }
}
