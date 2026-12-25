import QtQuick
import "../theme"
import "../primitives"
import "../services"

// The launcher box: RUN header, prompt, results, key legend.
// Pure view plus keyboard handling; Launcher.qml owns the window.
Rectangle {
  id: root
  signal close()
  property alias text: input.text
  // Re-evaluates when apps load, file results arrive, or a setting changes.
  property var results: (Search.apps.length + Search.fileHits.length + (Search.fileRanFor.length) + (Theme.themeName.length) + (Network.wifiEnabled ? 1 : 0) + (Notifs.dnd ? 1 : 0) + (Night.enabled ? 1 : 0) + (Audio.muted ? 1 : 0) + ((Audio.source?.audio?.muted ?? false) ? 1 : 0) + Clipboard.items.length + (Clipboard.ready ? 1 : 0) + Search.armed.length) >= 0 ? Search.query(input.text) : []
  readonly property string mode: { const c = input.text.replace(/^\s+/, "")[0]; return c === "=" ? "Calc" : c === ">" ? "Command" : c === "/" ? "Files" : c === ":" ? "Settings" : c === "#" ? "Clipboard" : "Apps"; }
  onModeChanged: { Search.armed = ""; if (mode === "Clipboard") Clipboard.refresh(); }
  Component.onCompleted: if (mode === "Clipboard") Clipboard.refresh()
  // New copies show while the list is open.
  Timer { interval: 1000; repeat: true; running: root.visible && root.mode === "Clipboard"; onTriggered: Clipboard.refresh() }
  onTextChanged: if (mode === "Files") Search.requestFiles(input.text.replace(/^\s+/, "").slice(1))
  property int current: 0
  readonly property int visibleRows: 8
  readonly property alias listView: list
  // Results also refresh when the app list reloads in the background. Keep the
  // selected item then; only a new query moves the selection back to the top.
  property string lastText: ""
  // True once the user moves the selection. Until then the best match stays
  // selected, even while the app list is still streaming in.
  property bool userPicked: false
  // True after the wheel or scroll bar moved the view: a list reload then
  // keeps the place instead of going back to the selected row.
  property bool userScrolled: false
  function restore() { if (userScrolled) scrollTo(firstRow); else reveal(); }
  onResultsChanged: {
    if (input.text !== lastText || !(userPicked || userScrolled)) { lastText = input.text; userPicked = false; userScrolled = false; current = 0; scrollTo(0); return; }
    const sel = selectedKey;
    const i = results.findIndex((r) => (r.key ?? r.entry?.id ?? r.label) === sel);
    current = i >= 0 ? i : Math.min(current, Math.max(0, results.length - 1));
    Qt.callLater(restore);
  }
  property string selectedKey: ""
  onCurrentChanged: { const r = results[current]; selectedKey = r ? (r.key ?? r.entry?.id ?? r.label) : ""; if (!userScrolled) reveal(); Search.armed = ""; }

  width: 560
  height: col.implicitHeight + 40
  color: Theme.paperRaised
  border.width: Theme.hairline
  border.color: Theme.ink

  function reset() { input.text = ""; current = 0; input.forceActiveFocus(); }
  function activate(i, alt) {
    const item = results[i];
    if (item && item.kind !== "hint" && (alt ? Search.runAlt(item) : Search.run(item))) close();
  }
  // The view shows rows firstRow .. firstRow + visibleRows - 1.
  property int firstRow: 0
  readonly property int maxFirst: Math.max(0, results.length - visibleRows)
  onFirstRowChanged: list.contentY = firstRow * 28
  function scrollTo(r) { firstRow = Math.max(0, Math.min(maxFirst, r)); list.contentY = firstRow * 28; }
  function scrollRows(d) { scrollTo(firstRow + d); }
  // Keep the selected row in view (snap, no slide).
  function reveal() {
    if (current < firstRow) scrollTo(current);
    else if (current >= firstRow + visibleRows) scrollTo(current - visibleRows + 1);
    else scrollTo(firstRow);
  }
  function pick(i) { userPicked = true; userScrolled = false; current = i; }
  function step(d) {
    if (results.length === 0) return;
    userPicked = true; userScrolled = false;
    if (results.length === 1) reveal();
    current = (current + d + results.length) % results.length;
  }

  Column {
    id: col
    x: 22; y: 20; width: parent.width - 44
    spacing: 0

    // ---- RUN ---- header
    Row {
      width: parent.width; height: 18; spacing: 14
      // Dashes fill each side exactly: n dashes of 6 px, gaps stretched so
      // both ends sit flush with the column and the title gap.
      component Dash: Item {
        id: dash
        width: (col.width - runLabel.width - 28) / 2; height: 18
        readonly property int n: Math.max(1, Math.floor((width + 4) / 10))
        Repeater {
          model: dash.n
          Rectangle {
            required property int index
            x: Math.round(index * (dash.width - 6) / Math.max(1, dash.n - 1))
            anchors.verticalCenter: parent.verticalCenter
            width: 6; height: 2; color: Theme.ink
          }
        }
      }
      Dash {}
      Label { id: runLabel; text: root.mode; size: Theme.sizeRow; anchors.verticalCenter: parent.verticalCenter }
      Dash {}
    }
    Item { width: 1; height: 16 }

    // Prompt
    Item {
      width: parent.width; height: 32
      Label { id: caret; width: 22; horizontalAlignment: Text.AlignHCenter; text: "▶"; size: Theme.sizeLabel; anchors.verticalCenter: parent.verticalCenter }
      TextInput {
        id: input
        x: 22; width: parent.width - 22 - count.width - 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.ink
        font.family: Theme.mono; font.pixelSize: Theme.sizeReadout
        cursorDelegate: Rectangle {
          width: 9; height: 20; color: Theme.ink
          SequentialAnimation on opacity {
            loops: Animation.Infinite; running: input.activeFocus
            NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: Theme.durBlink }
            NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: Theme.durBlink }
          }
        }
        focus: true
        Keys.onUpPressed: root.step(-1)
        Keys.onDownPressed: root.step(1)
        Keys.onTabPressed: root.step(1)
        Keys.onBacktabPressed: root.step(-1)
        Keys.onEscapePressed: root.close()
        Keys.onReturnPressed: (e) => root.activate(root.current, e.modifiers & Qt.ShiftModifier)
        Keys.onEnterPressed: (e) => root.activate(root.current, e.modifiers & Qt.ShiftModifier)
        Keys.onPressed: (e) => {
          // Shift+Delete removes the selected clipboard entry.
          if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier) && root.results[root.current]?.kind === "clip") {
            Clipboard.remove(root.results[root.current].clip); e.accepted = true; return;
          }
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
        text: root.results.length && ["app", "file", "action", "clip"].includes(root.results[0].kind) ? (root.current + 1) + " / " + root.results.length : ""
        tone: "muted"; size: Theme.sizeCaption
      }
    }
    Rule { width: parent.width; weight: Theme.sectionRule }
    Item { width: 1; height: 12 }

    // Results: 8 rows visible. The view moves in whole rows only: the wheel
    // scrolls one row per notch, there is no flick or overshoot, and the
    // scroll bar on the right can be clicked or dragged.
    Item {
      width: parent.width
      height: Math.max(rowH, Math.min(root.results.length, root.visibleRows) * rowH)
      readonly property int rowH: 28
      readonly property bool scrollable: root.results.length > root.visibleRows

      ListView {
        id: list
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: parent.width - (parent.scrollable ? 14 : 0)
        clip: true
        interactive: false
        model: root.results
        // A model reset scrolls back to the top; restore the place.
        onCountChanged: root.restore()
        delegate: Rectangle {
          id: row
          required property var modelData
          required property int index
          readonly property bool on: index === root.current && modelData.kind !== "hint"
          width: list.width; height: 28
          color: on ? Theme.ink : hover.containsMouse ? Theme.inkFaint : "transparent"
          Label {
            x: 0; width: 22; height: parent.height
            horizontalAlignment: Text.AlignHCenter
            text: row.on ? "▶" : ""; tone: "paper"; size: Theme.sizeLabel
          }
          Label {
            x: 22; width: parent.width - 22 - kind.width - 16; height: parent.height
            elide: Text.ElideRight
            text: row.modelData.label; size: Theme.sizeBody
            caps: row.modelData.kind === "app"
            tone: row.on ? "paper" : row.modelData.kind === "hint" ? "muted" : "ink"
          }
          Label {
            id: kind
            anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height
            text: row.modelData.right; size: Theme.sizeCaption
            // File paths keep their tail ("…/datum/shell"), which is the useful part.
            width: Math.min(implicitWidth, parent.width * 0.45)
            elide: row.modelData.kind === "file" ? Text.ElideLeft : Text.ElideRight
            caps: row.modelData.kind !== "file"
            tone: row.on ? "paper" : "muted"; opacity: row.on ? 0.7 : 1
          }
          // Hover only tints the row; click selects and opens. The keyboard
          // selection never moves under a resting or scrolling pointer.
          MouseArea {
            id: hover
            anchors.fill: parent; hoverEnabled: true
            onClicked: { root.pick(row.index); root.activate(row.index); }
          }
        }
        Label {
          visible: root.results.length === 0
          height: 28; x: 22
          text: "No matches"; tone: "muted"; size: Theme.sizeBody; caps: false
        }
      }

      // Wheel: three rows per notch; a touchpad moves with the fingers. A
      // MouseArea on top, not a WheelHandler: that one never got the event
      // here. It takes no buttons, so clicks and hover reach the rows.
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        property real acc: 0                 // rows not scrolled yet
        onWheel: (w) => {
          const a = w.angleDelta.y;
          acc -= a % 120 === 0 ? a / 40 : a / 120;   // whole notches, else touchpad
          const rows = Math.trunc(acc);
          if (rows !== 0) { acc -= rows; root.userScrolled = true; root.scrollRows(rows); }
        }
      }

      // Scroll bar: faint track, ink thumb. Click the track to jump there,
      // drag the thumb to scroll.
      Item {
        id: track
        visible: parent.scrollable
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 8
        Rectangle { anchors.fill: parent; color: Theme.inkFaint; radius: Theme.radiusCell }
        Rectangle {
          id: thumb
          width: parent.width; radius: Theme.radiusCell
          height: Math.max(24, track.height * root.visibleRows / Math.max(1, root.results.length))
          y: (track.height - height) * root.firstRow / Math.max(1, root.results.length - root.visibleRows)
          color: drag.pressed ? Theme.signal : Theme.ink
        }
        MouseArea {
          id: drag
          anchors.fill: parent
          anchors.margins: -4          // easier to hit
          property real grab: -1
          function rowAt(y) {
            const span = track.height - thumb.height;
            return Math.round(Math.max(0, Math.min(1, (y - grab) / Math.max(1, span))) * (root.results.length - root.visibleRows));
          }
          onPressed: (m) => {
            const y = m.y - 4;
            grab = (y >= thumb.y && y <= thumb.y + thumb.height) ? y - thumb.y : thumb.height / 2;
            root.userScrolled = true; root.scrollTo(rowAt(y));
          }
          onPositionChanged: (m) => { if (pressed) root.scrollTo(rowAt(m.y - 4)); }
        }
      }
    }
    // Clipboard preview: the selected image, or the whole text.
    Item {
      id: preview
      readonly property var clip: root.mode === "Clipboard" ? root.results[root.current]?.clip ?? null : null
      readonly property bool image: Clipboard.isImage(clip)
      onClipChanged: Clipboard.preview(clip)
      visible: clip !== null
      width: parent.width; height: visible ? 172 : 0
      Ticks { x: 0; y: 12; width: parent.width; height: 160 }
      Image {
        id: shotPrev
        visible: preview.image
        x: 10; y: 22; width: parent.width - 20; height: 140
        source: preview.image && Clipboard.previewPath ? "file://" + Clipboard.previewPath : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true; cache: false; smooth: true
      }
      Text {
        visible: !preview.image
        x: 14; y: 24; width: parent.width - 28; height: 136
        text: preview.clip?.text ?? ""
        color: Theme.ink; font.family: Theme.mono; font.pixelSize: Theme.sizeHint
        wrapMode: Text.WrapAnywhere; elide: Text.ElideRight; maximumLineCount: 8
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
      }
    }
    Item { width: 1; height: 12 }
    Rule { width: parent.width }
    Item { width: 1; height: 10 }
    KeyLegend {
      fill: col.width
      readonly property var select: ["Select", ["▲", "▼"], (i) => root.step(i ? 1 : -1)]
      readonly property var end: ["Close", "Esc", () => root.close()]
      function run(label, alt) { return [label, alt ? "⇧ ↵" : "↵", () => root.activate(root.current, alt)]; }
      function prefix(label, c) { return [label, c, () => { input.text = c; input.forceActiveFocus(); }]; }
      pairs: root.mode === "Files" ? [run("Open", false), run("Folder", true), select, end]
           : root.mode === "Settings" ? [run("Run", false), select, end]
           : root.mode === "Clipboard" ? [run("Copy", false), ["Remove", "⇧ Del", () => { const r = root.results[root.current]; if (r?.kind === "clip") Clipboard.remove(r.clip); }], select, end]
           : [prefix("Calc", "="), prefix("Command", ">"), prefix("Files", "/"), prefix("Settings", ":"), prefix("Clipboard", "#"), end]
    }
  }
}
