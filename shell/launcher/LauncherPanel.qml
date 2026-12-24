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
  onResultsChanged: current = 0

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
  function step(d) {
    if (results.length === 0) return;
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
      Label { id: runLabel; text: input.text.startsWith("=") ? "Calc" : input.text.startsWith(">") ? "Command" : "Run"; size: 14; anchors.verticalCenter: parent.verticalCenter }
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
        text: root.results.length && root.results[0].kind === "app" ? root.results.length + (root.results.length === 1 ? " match" : " matches") : ""
        tone: "muted"; size: Theme.sizeCaption
      }
    }
    Rule { width: parent.width; weight: Theme.sectionRule }
    Item { width: 1; height: 12 }

    // Results
    Column {
      width: parent.width
      Repeater {
        model: root.results
        Rectangle {
          id: row
          required property var modelData
          required property int index
          readonly property bool on: index === root.current && modelData.kind !== "hint"
          width: parent.width; height: 28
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
            onEntered: root.current = row.index
            onClicked: root.activate(row.index)
          }
        }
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
    KeyLegend { pairs: [["Select", "▲ ▼"], ["Open", "↵"], ["Mode", "= >"], ["End", "Esc"]] }
  }
}
