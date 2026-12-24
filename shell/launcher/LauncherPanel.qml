import QtQuick
import "../theme"
import "../primitives"

// The launcher box: RUN header, prompt, results, key legend.
// Pure view plus keyboard handling; Launcher.qml owns the window.
Rectangle {
  id: root
  signal close()
  property alias text: input.text
  property var results: Search.apps.length >= 0 ? Search.query(input.text) : []
  property int current: 0
  readonly property int visibleRows: 8
  readonly property alias listView: list
  // Results also refresh when the app list reloads in the background. Keep the
  // selected item then; only a new query moves the selection back to the top.
  property string lastText: ""
  // True once the user moves the selection. Until then the best match stays
  // selected, even while the app list is still streaming in.
  property bool userPicked: false
  onResultsChanged: {
    if (input.text !== lastText || !userPicked) { lastText = input.text; userPicked = false; current = 0; return; }
    const sel = selectedKey;
    const i = results.findIndex((r) => (r.entry?.id ?? r.label) === sel);
    current = i >= 0 ? i : Math.min(current, Math.max(0, results.length - 1));
  }
  property string selectedKey: ""
  onCurrentChanged: { const r = results[current]; selectedKey = r ? (r.entry?.id ?? r.label) : ""; reveal(); }

  width: 560
  height: col.implicitHeight + 40
  color: Theme.paperRaised
  border.width: Theme.hairline
  border.color: Theme.ink

  function reset() { input.text = ""; current = 0; input.forceActiveFocus(); }
  function activate(i) {
    const item = results[i];
    if (item && item.kind !== "hint" && Search.run(item)) close();
  }
  // Keep the selected row in view (snap, no slide).
  function reveal() { if (list.count > 0) list.positionViewAtIndex(current, ListView.Contain); }
  function pick(i) { userPicked = true; current = i; }
  function step(d) {
    if (results.length === 0) return;
    userPicked = true;
    current = (current + d + results.length) % results.length;
  }

  Column {
    id: col
    x: 22; y: 20; width: parent.width - 44
    spacing: 0

    // ---- RUN ---- header
    Row {
      width: parent.width; height: 18; spacing: 14
      component Dash: Item {
        width: (col.width - runLabel.width - 28) / 2; height: 18
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          Repeater { model: Math.floor(parent.parent.width / 10); Rectangle { width: 6; height: 2; color: Theme.ink } }
        }
      }
      Dash {}
      Label { id: runLabel; text: input.text.startsWith("=") ? "Calc" : input.text.startsWith(">") ? "Command" : "Apps"; size: 14; anchors.verticalCenter: parent.verticalCenter }
      Dash {}
    }
    Item { width: 1; height: 16 }

    // Prompt
    Item {
      width: parent.width; height: 32
      Label { id: caret; text: "▶"; size: 16; anchors.verticalCenter: parent.verticalCenter }
      TextInput {
        id: input
        x: 26; width: parent.width - 26 - count.width - 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.ink
        font.family: Theme.mono; font.pixelSize: 18
        cursorDelegate: Rectangle {
          width: 9; height: 20; color: Theme.ink
          SequentialAnimation on opacity {
            loops: Animation.Infinite; running: input.activeFocus
            NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 530 }
            NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 530 }
          }
        }
        focus: true
        Keys.onUpPressed: root.step(-1)
        Keys.onDownPressed: root.step(1)
        Keys.onTabPressed: root.step(1)
        Keys.onBacktabPressed: root.step(-1)
        Keys.onEscapePressed: root.close()
        Keys.onReturnPressed: root.activate(root.current)
        Keys.onEnterPressed: root.activate(root.current)
        Keys.onPressed: (e) => {
          if (e.key === Qt.Key_PageDown) { root.pick(Math.min(root.results.length - 1, root.current + root.visibleRows)); e.accepted = true; return; }
          if (e.key === Qt.Key_PageUp) { root.pick(Math.max(0, root.current - root.visibleRows)); e.accepted = true; return; }
          // Ctrl+N / Ctrl+P / Ctrl+J / Ctrl+K like a terminal picker
          if (e.modifiers & Qt.ControlModifier) {
            if (e.key === Qt.Key_N || e.key === Qt.Key_J) { root.step(1); e.accepted = true; }
            else if (e.key === Qt.Key_P || e.key === Qt.Key_K) { root.step(-1); e.accepted = true; }
          }
        }
      }
      Label {
        id: count
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: root.results.length && root.results[0].kind === "app" ? (root.current + 1) + " / " + root.results.length : ""
        tone: "muted"; size: Theme.sizeCaption
      }
    }
    Rule { width: parent.width; weight: Theme.sectionRule }
    Item { width: 1; height: 12 }

    // Results: 8 rows visible, the rest scroll.
    ListView {
      id: list
      width: parent.width
      height: Math.max(28, Math.min(root.results.length, root.visibleRows) * 28)
      clip: true
      interactive: true
      boundsBehavior: Flickable.StopAtBounds
      model: root.results
      // A model reset scrolls back to the top; restore the selected row.
      onCountChanged: root.reveal()
      delegate: Rectangle {
        id: row
        required property var modelData
        required property int index
        readonly property bool on: index === root.current && modelData.kind !== "hint"
        width: list.width - (bar.visible ? 8 : 0); height: 28
        color: on ? Theme.ink : "transparent"
        Label {
          x: 0; width: 22; height: parent.height
          horizontalAlignment: Text.AlignHCenter
          text: row.on ? "▶" : ""; tone: "paper"; size: 11
        }
        Label {
          x: 22; width: parent.width - 22 - kind.width - 16; height: parent.height
          elide: Text.ElideRight
          text: row.modelData.label; size: 13
          caps: row.modelData.kind === "app"
          tone: row.on ? "paper" : row.modelData.kind === "hint" ? "muted" : "ink"
        }
        Label {
          id: kind
          anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height
          text: row.modelData.right; size: Theme.sizeCaption
          tone: row.on ? "paper" : "muted"; opacity: row.on ? 0.7 : 1
        }
        MouseArea {
          anchors.fill: parent; hoverEnabled: true
          // Only follow the pointer when it actually moves, so a resting
          // mouse under the list does not steal the selection while scrolling.
          property point last: Qt.point(-1, -1)
          onPositionChanged: (m) => { if (last.x >= 0 && (m.x !== last.x || m.y !== last.y)) root.pick(row.index); last = Qt.point(m.x, m.y); }
          onClicked: root.activate(row.index)
        }
      }
      // Scroll position as a thin ink bar on the right edge.
      Rectangle {
        id: bar
        visible: list.contentHeight > list.height
        anchors.right: parent.right
        width: 2
        y: list.visibleArea.yPosition * list.height
        height: list.visibleArea.heightRatio * list.height
        color: Theme.ink
      }
      Label {
        visible: root.results.length === 0
        height: 28; x: 22
        text: "No matches"; tone: "muted"; size: 13; caps: false
      }
    }
    Item { width: 1; height: 12 }
    Rule { width: parent.width }
    Item { width: 1; height: 10 }
    KeyLegend { pairs: [["Select", "▲ ▼"], ["Open", "↵"], ["Calc", "="], ["Command", ">"], ["End", "Esc"]] }
  }
}
