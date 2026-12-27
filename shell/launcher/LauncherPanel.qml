import QtQuick
import Quickshell
import Quickshell.Widgets
import "../theme"
import "../primitives"
import "../services"

// The launcher box: prompt, mode tabs, results with app icons, key hints.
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
  // Reads the text, not `mode`: mode can still hold the old value here when
  // the whole text arrives at once (prefilled, or a click on the Files tab).
  onTextChanged: { const t = input.text.replace(/^\s+/, ""); if (t[0] === "/") Search.requestFiles(t.slice(1)); }
  property int current: 0
  // 8 rows, or fewer where the box would pass maxHeight.
  property real maxHeight: 832
  readonly property int visibleRows: Math.max(3, Math.min(8, Math.floor((maxHeight - 166 - (mode === "Clipboard" ? 172 : 0)) / rowH)))
  readonly property int rowH: Theme.controlL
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
    if (input.text !== lastText || !(userPicked || userScrolled)) { lastText = input.text; userPicked = false; userScrolled = false; current = firstPick(); syncKey(); scrollTo(0); return; }
    const sel = selectedKey;
    const i = results.findIndex((r) => (r.key ?? r.entry?.id ?? r.label) === sel);
    current = i >= 0 ? i : Math.min(current, Math.max(0, results.length - 1));
    if (!selectable(current)) current = firstPick();
    syncKey();
    Qt.callLater(restore);
  }
  property string selectedKey: ""
  function syncKey() { const r = results[current]; selectedKey = r ? (r.key ?? r.entry?.id ?? r.label) : ""; }
  onCurrentChanged: { syncKey(); if (!userScrolled) reveal(); Search.armed = ""; }
  // Section names ("head") and hints are never selected.
  function selectable(i) { const k = results[i]?.kind; return k !== undefined && k !== "head" && k !== "hint"; }
  function firstPick() { return Math.max(0, results.findIndex((r) => r.kind !== "head")); }
  readonly property var picks: results.map((r, i) => i).filter((i) => selectable(i))

  width: 640
  height: col.implicitHeight + 2
  color: Theme.paperRaised
  border.width: Theme.hairline
  border.color: Theme.ink

  function reset() { input.text = ""; current = firstPick(); input.forceActiveFocus(); }
  function activate(i, alt) {
    const item = results[i];
    if (selectable(i) && (alt ? Search.runAlt(item) : Search.run(item))) close();
  }
  // The view shows rows firstRow .. firstRow + visibleRows - 1.
  property int firstRow: 0
  readonly property int maxFirst: Math.max(0, results.length - visibleRows)
  onFirstRowChanged: list.contentY = firstRow * rowH
  function scrollTo(r) { firstRow = Math.max(0, Math.min(maxFirst, r)); list.contentY = firstRow * rowH; }
  function scrollRows(d) { scrollTo(firstRow + d); }
  // Keep the selected row in view (snap, no slide).
  function reveal() {
    // The first pick brings the section name above it into view.
    if (current === firstPick()) scrollTo(0);
    else if (current < firstRow) scrollTo(current);
    else if (current >= firstRow + visibleRows) scrollTo(current - visibleRows + 1);
    else scrollTo(firstRow);
  }
  function pick(i) { userPicked = true; userScrolled = false; current = i; reveal(); }
  function step(d) {
    if (!picks.length) return;
    const at = picks.indexOf(current);
    pick(picks[at < 0 ? 0 : (at + d + picks.length) % picks.length]);
  }
  // Page keys stop at the ends.
  function page(d) {
    if (picks.length) pick(picks[Math.max(0, Math.min(picks.length - 1, picks.indexOf(current) + d * visibleRows))]);
  }
  // Mode tabs: swap the prefix, keep what is typed (Calc keeps only a sum).
  readonly property var modes: [["Apps", ""], ["Files", "/"], ["Settings", ":"], ["Clipboard", "#"], ["Calc", "="], ["Command", ">"]]
  function setMode(prefix) {
    const typed = input.text.replace(/^\s*[=>\/:#]?\s*/, "");
    input.text = prefix + (prefix === "=" && !/^[\d.(-]/.test(typed) ? "" : typed);
    input.forceActiveFocus();
  }
  // Plain text to StyledText, with the typed letters underlined.
  function marked(label, q) {
    const esc = (t) => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    const i = q ? label.toLowerCase().indexOf(q) : -1;
    return i < 0 ? esc(label) : esc(label.slice(0, i)) + "<u>" + esc(label.slice(i, i + q.length)) + "</u>" + esc(label.slice(i + q.length));
  }

  Column {
    id: col
    x: 1; y: 1; width: parent.width - 2
    spacing: 0

    // Prompt
    Item {
      width: parent.width; height: 56
      TextInput {
        id: input
        x: 22; width: parent.width - 44 - count.width - 12
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: Theme.ink
        font.family: Theme.sans; font.pixelSize: Theme.sizeTitle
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
          if (e.key === Qt.Key_PageDown) { root.page(1); e.accepted = true; return; }
          if (e.key === Qt.Key_PageUp) { root.page(-1); e.accepted = true; return; }
          // Ctrl+N / Ctrl+P / Ctrl+J / Ctrl+K like a terminal picker
          if (e.modifiers & Qt.ControlModifier) {
            if (e.key === Qt.Key_N || e.key === Qt.Key_J) { root.step(1); e.accepted = true; }
            else if (e.key === Qt.Key_P || e.key === Qt.Key_K) { root.step(-1); e.accepted = true; }
          }
        }
      }
      // What this mode searches, until something is typed. Files, Calc and
      // Command say it in the list instead.
      Text {
        readonly property string typed: input.text.trim()
        visible: typed === "" || typed === ":" || typed === "#"
        x: input.x + input.cursorRectangle.x + 16
        anchors.verticalCenter: parent.verticalCenter
        text: typed === ":" ? "Search settings and actions" : typed === "#" ? "Search the clipboard" : "Search apps"
        color: Theme.inkMuted
        font.family: Theme.sans; font.pixelSize: Theme.sizeTitle
        renderType: Text.NativeRendering
      }
      Label {
        id: count
        anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter
        text: root.picks.length > 1 ? (root.picks.indexOf(root.current) + 1) + " / " + root.picks.length : ""
        tone: "muted"; size: Theme.sizeCaption
      }
    }
    Rule { width: parent.width; weight: Theme.sectionRule }

    // Mode tabs. The cap is the prefix that switches from the keyboard.
    Item {
      width: parent.width; height: 44
      Row {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
          model: root.modes
          Cell {
            id: modeCell
            required property var modelData
            height: Theme.controlM
            implicitWidth: tab.implicitWidth + 20
            kind: root.mode === modelData[0] ? "inverse" : "occupied"
            onClicked: root.setMode(modelData[1])
            Row {
              id: tab
              spacing: 7
              KeyCap { visible: text !== ""; text: modeCell.modelData[1]; ink: modeCell.textColor }
              Label { height: 20; text: modeCell.modelData[0]; caps: false; color: modeCell.textColor }
            }
          }
        }
      }
    }
    Rule { width: parent.width; faint: true }
    Item { width: 1; height: 8 }

    // Results: 8 rows visible. The view moves in whole rows only: the wheel
    // scrolls one row per notch, there is no flick or overshoot, and the
    // scroll bar on the right can be clicked or dragged.
    Item {
      x: 10; width: parent.width - 20
      height: Math.max(1, Math.min(root.results.length, root.visibleRows)) * root.rowH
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
          readonly property bool head: modelData.kind === "head"
          readonly property bool on: index === root.current && root.selectable(index)
          readonly property bool armed: on && !!modelData.armed
          readonly property color textOn: armed ? Theme.onSignal : Theme.paper
          readonly property bool app: modelData.kind === "app"
          readonly property bool mono: ["cmd", "cmdterm", "clip", "calc"].includes(modelData.kind)
          width: list.width; height: root.rowH
          radius: Theme.radiusCell
          color: armed ? Theme.signal : on ? Theme.ink : hover.containsMouse && !head && modelData.kind !== "hint" ? Theme.inkFaint : "transparent"
          Label {
            visible: row.head
            x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 7
            text: row.head ? row.modelData.label : ""; tone: "muted"; size: Theme.sizeCaption
          }
          // Not asynchronous: after a config reload the new loader thread
          // draws theme icons blank until the shell restarts.
          IconImage {
            visible: row.app
            x: 12; anchors.verticalCenter: parent.verticalCenter
            implicitSize: 22
            source: row.app ? Quickshell.iconPath(row.modelData.entry.icon || "application-x-executable", "application-x-executable") : ""
          }
          Text {
            visible: !row.head
            x: row.app ? 46 : 12
            width: parent.width - x - kind.width - (enter.visible ? enter.width + 12 : 0) - 24
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            textFormat: row.app ? Text.StyledText : Text.PlainText
            text: row.app ? root.marked(row.modelData.label, row.modelData.match) : row.modelData.label
            color: row.on ? row.textOn : row.modelData.kind === "hint" ? Theme.inkMuted : Theme.ink
            font.family: row.mono ? Theme.mono : Theme.sans
            font.pixelSize: row.mono ? Theme.sizeBody : Theme.sizeRow
            renderType: Text.NativeRendering
          }
          Label {
            id: kind
            anchors.right: enter.visible ? enter.left : parent.right; anchors.rightMargin: 12; height: parent.height
            text: row.modelData.right
            // File paths keep their tail ("…/datum/shell"), which is the useful part.
            width: Math.min(implicitWidth, parent.width * 0.45)
            elide: row.modelData.kind === "file" ? Text.ElideLeft : Text.ElideRight
            caps: false
            color: row.on ? row.textOn : Theme.inkMuted; opacity: row.on && !row.armed ? 0.7 : 1
          }
          KeyCap {
            id: enter
            visible: row.on
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            text: "↵"; ink: row.textOn
          }
          // Hover only tints the row; click selects and opens. The keyboard
          // selection never moves under a resting or scrolling pointer.
          MouseArea {
            id: hover
            anchors.fill: parent; hoverEnabled: true
            enabled: root.selectable(row.index)
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.pick(row.index); root.activate(row.index); }
          }
        }
        Label {
          visible: root.results.length === 0
          height: root.rowH; x: 12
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
          color: Theme.ink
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
      x: 22; width: parent.width - 44; height: visible ? 172 : 0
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
        wrapMode: Text.WrapAnywhere; elide: Text.ElideRight; maximumLineCount: 7
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
      }
    }
    Item { width: 1; height: 10 }
    Rule { width: parent.width; faint: true }
    Item {
      width: parent.width; height: Theme.controlL
      KeyLegend {
        x: 22; anchors.verticalCenter: parent.verticalCenter
        function run(label, alt) { return [label, alt ? "⇧ ↵" : "↵", () => root.activate(root.current, alt)]; }
        readonly property var remove: ["Remove", "⇧ Del", () => { const r = root.results[root.current]; if (r?.kind === "clip") Clipboard.remove(r.clip); }]
        pairs: [run(({ Settings: "Run", Command: "Run", Clipboard: "Copy", Calc: "Copy" })[root.mode] ?? "Open", false)]
          .concat(root.mode === "Files" ? [run("Folder", true)] : root.mode === "Clipboard" ? [remove] : [],
                  [["Select", ["▲", "▼"], (i) => root.step(i ? 1 : -1)], ["Close", "Esc", () => root.close()]])
      }
    }
  }
}
