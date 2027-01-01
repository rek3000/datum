import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Overview: every workspace in use as a numbered frame on one sheet, like a
// contact sheet (docs/components.md). Windows sit at their real place and
// size as live captures, with the app on a tab (titles are never shown).
// Empty workspaces are small numbers below, with a + to add one.
// When one covers another (fullscreen, floating, groups), that workspace
// spreads its windows side by side, so every window shows.
// Runs in its own GPU-rendered process (shell/overview.qml), started by
// OverviewLauncher in the shell: Super+W or `qs -c datum ipc call overview
// toggle`. The shell itself renders in software, which cannot draw captures.
//   click or ↵    focus that window
//   click a frame go to that workspace
//   drag a window onto a frame, a number or +: move it there
//   arrows / Tab  select a window or an empty workspace   1-9 go to workspace   Shift+1-9 send the window
//   Q close the window   + add a workspace   - remove the selected one   Esc close
Scope {
  id: root
  property bool open: false
  function toggle() { open = !open; }

  IpcHandler {
    target: "overview"
    function toggle(): void { root.toggle(); }
    function open(): void { root.open = true; }
    function close(): void { root.open = false; }
  }
  signal closed()
  onOpenChanged: if (!open) closed()

  LazyLoader {
    active: root.open && Compositor.isHyprland
    PanelWindow {
      id: win
      readonly property var mon: Hyprland.focusedMonitor
      screen: Quickshell.screens.find((s) => s.name === mon?.name) ?? Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-overview"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Theme.paper

      Component.onCompleted: openedAt = Date.now()
      // Ask for fresh window positions once Quickshell has its first monitor
      // list. Asking earlier (this process has just started) loses that list,
      // and the overview then marked workspace 1 as the current one.
      Timer {
        interval: 20; repeat: true; triggeredOnStart: true
        running: true
        onTriggered: {
          if (!Hyprland.monitors.values.length) return;
          running = false;
          Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces();
        }
      }
      property real openedAt: 0

      // ---- data ----
      // Monitor geometry in logical pixels, by Hyprland monitor id.
      readonly property var monitors: {
        const out = {};
        for (const m of Hyprland.monitors.values) {
          const o = m.lastIpcObject ?? {};
          const rot = (o.transform ?? 0) % 2 === 1;
          const s = o.scale || 1;
          out[m.id] = { x: o.x ?? 0, y: o.y ?? 0, w: (rot ? o.height : o.width) / s || 1920, h: (rot ? o.width : o.height) / s || 1080 };
        }
        return out;
      }
      readonly property int activeWs: Hyprland.focusedWorkspace?.id ?? 1
      readonly property int wsBase: Math.floor(activeWs / 10) * 10   // this screen's 1-9
      // [{ id, monitor, windows: [{ t: toplevel, x, y, w, h }] }], in logical
      // pixels from the screen's corner: workspaces with windows plus the active one.
      readonly property var sheets: {
        const by = {};
        for (const t of Hyprland.toplevels.values) {
          const o = t.lastIpcObject;
          const ws = o?.workspace?.id ?? t.workspace?.id ?? 0;
          // Hidden: swallowed windows, and the back windows of a group. Show the group's.
          if (!o?.at || !o?.size || ws <= 0 || (o.hidden && !o.grouped?.length)) continue;
          (by[ws] = by[ws] ?? { id: ws, monitor: o.monitor ?? 0, windows: [] }).windows.push(t);
        }
        if (!by[activeWs]) by[activeWs] = { id: activeWs, monitor: Hyprland.focusedMonitor?.id ?? 0, windows: [] };
        for (const k in by) by[k].windows = place(by[k].windows, monitors[by[k].monitor] ?? { x: 0, y: 0, w: 1920, h: 1080 });
        return Object.values(by).sort((a, b) => a.id - b.id);
      }
      // Real places, or spread when a window covers another one.
      function place(list, m) {
        const real = list.map((t) => { const o = t.lastIpcObject; return { t: t, x: o.at[0] - m.x, y: o.at[1] - m.y, w: Math.max(1, o.size[0]), h: Math.max(1, o.size[1]) }; });
        const over = (a, b) => Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x) > 8 && Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) > 8;
        return real.some((a, i) => real.some((b, j) => j > i && over(a, b))) ? spread(real, m) : real;
      }
      // Rows of windows in reading order. Every row count is tried, and the one
      // that shows the windows largest wins. Nothing grows past its real size.
      function spread(list, m) {
        const gap = m.w * 0.015, n = list.length;
        list = list.slice().sort((a, b) => a.y + a.h / 2 - b.y - b.h / 2 || a.x + a.w / 2 - b.x - b.w / 2 || (String(a.t.address) < String(b.t.address) ? -1 : 1));
        let best = null, most = -1;
        for (let r = 1; r <= n; r++) {
          const rowH = (m.h - gap * (r + 1)) / r;
          const out = [];
          let area = 0;
          for (let i = 0; i < r; i++) {
            const row = list.slice(Math.floor(i * n / r), Math.floor((i + 1) * n / r));
            const ks = row.map((p) => Math.min(1, rowH / p.h));
            const fit = Math.min(1, (m.w - gap * (row.length + 1)) / row.reduce((s, p, j) => s + p.w * ks[j], 0));
            const used = row.reduce((s, p, j) => s + p.w * ks[j] * fit, gap * (row.length - 1));
            let x = (m.w - used) / 2;
            row.forEach((p, j) => {
              const w = p.w * ks[j] * fit, h = p.h * ks[j] * fit;
              out.push({ t: p.t, x: x, y: gap + i * (rowH + gap) + (rowH - h) / 2, w: w, h: h });
              x += w + gap; area += w * h;
            });
          }
          if (area > most) { most = area; best = out; }
        }
        return best;
      }
      // Reading order for the keyboard: workspace, then left to right, top to bottom.
      readonly property var order: [].concat(...Array.from(sheets).map((s) => s.windows.slice().sort((a, b) =>
        Math.abs(a.y - b.y) > 40 ? a.y - b.y : a.x - b.x).map((p) => p.t)))
      // All that the keys can select, in reading order: windows, the empty
      // frame, then the empty workspaces below. Places are on the grid.
      readonly property var stops: {
        const out = [];
        Array.from(sheets).forEach((s, i) => {
          const k = frameW / (monitors[s.monitor]?.w ?? 1920), row = Math.floor(i / cols);
          const x = (i % cols) * (frameW + gutter), y = row * (frameH + headH + gutter);
          if (!s.windows.length) out.push({ t: null, id: s.id, row: row, x: x + frameW / 2, y: y + frameH / 2 });
          for (const t of order) {
            const p = s.windows.find((w) => w.t === t);
            if (p) out.push({ t: t, id: s.id, row: row, x: x + (p.x + p.w / 2) * k, y: y + (p.y + p.h / 2) * k });
          }
        });
        spare.forEach((w, i) => out.push({ t: null, id: w.id, row: rows, x: slots.x - grid.x + i * (64 + slots.spacing) + 32, y: rows * (frameH + headH + gutter) + 20 }));
        return out;
      }
      // The selection: a window, or (spot) an empty workspace.
      // Starts on the window in use, or on the empty workspace you are on.
      property var selected: null
      property int spot: 0
      property int where: 0              // the workspace of the selection
      property bool picked: false
      function choose(p) { selected = p?.t ?? null; spot = p && !p.t ? p.id : 0; where = p?.id ?? 0; }
      function pick(t) { picked = true; choose(stops.find((p) => p.t === t) ?? { t: t, id: where }); }
      function pickSpot(id) { picked = true; choose({ t: null, id: id }); }
      function keyPick(p) { rest = null; picked = true; choose(p); }
      // Only a pointer that moves selects. A frame that is drawn again under a
      // pointer at rest does not take the selection from the keys.
      property var rest: null
      function hover(t, p) {
        if (!rest || selected === t) rest = p;
        else if (Math.hypot(p.x - rest.x, p.y - rest.y) > 4) { rest = p; pick(t); }
      }
      onStopsChanged: {
        const here = stops.find((p) => selected ? p.t === selected : spot && !p.t && p.id === spot);
        if (picked && here) { where = here.id; return; }
        // The window closed, or the workspace was filled or removed: stay there.
        const near = picked && (stops.find((p) => p.id === where) ?? stops.filter((p) => p.id < where).pop());
        if (near) return choose(near);
        const age = (p) => p.t.lastIpcObject?.focusHistoryID ?? 1e9;
        choose(stops.find((p) => !p.t && p.id === activeWs) ?? stops.filter((p) => p.t).reduce((a, b) => a && age(a) <= age(b) ? a : b, null));
      }

      function addr(t) { return "address:0x" + String(t.address).replace(/^0x/, ""); }
      // Close first, then act: when the sheet goes away, Hyprland gives focus
      // back to the last window, and that would undo a focus sent before it.
      function leave(act) { if (!acting) { acting = act; visible = false; leaving.start(); } }
      property var acting: null
      Timer { id: leaving; interval: 60; onTriggered: { win.acting(); root.open = false; } }
      function focusWindow(t) {
        const cmd = 'hl.dsp.focus({ window = "' + addr(t) + '" })';
        leave(() => Hyprland.dispatch(cmd));
      }
      function goTo(id) { leave(() => Compositor.focusWorkspace(id)); }
      function moveTo(t, id) {
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + Number(id) + ', window = "' + addr(t) + '", follow = false })');
        reread();
      }
      // Twice: an app can need a moment to close, and a layout to settle.
      property int again: 0
      function reread() { again = 2; refresh.restart(); }
      Timer { id: refresh; interval: 120; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces(); if (--win.again > 0) restart(); } }
      // A window that opens now has no place yet.
      readonly property int opened: Hyprland.toplevels.values.length
      onOpenedChanged: reread()
      function closeWindow(t) { Hyprland.dispatch('hl.dsp.window.close({ window = "' + addr(t) + '" })'); reread(); }

      // ---- workspaces of this screen ----
      readonly property var spaces: Compositor.workspacesOn(screen)
      readonly property var spare: spaces.filter((w) => !sheets.some((s) => s.id === w.id))
      readonly property int count: Compositor.countOn(screen)
      function add() {
        if (count >= 9) return;
        const id = wsBase + count + 1;
        Compositor.addWorkspace(screen);
        Qt.callLater(() => pickSpot(id));
      }
      function remove(id) { if (count > 1 && spaces.some((w) => w.id === id)) { Compositor.removeWorkspace(screen, id); reread(); } }
      function removeSelected() { remove(where || activeWs); }
      function enter() { if (selected) focusWindow(selected); else goTo(spot || activeWs); }
      function send(n) { if (selected) { picked = true; moveTo(selected, wsBase + n); } }
      function step(d) {
        const i = stops.findIndex((p) => selected ? p.t === selected : !p.t && p.id === spot);
        if (stops.length) keyPick(stops[(Math.max(0, i) + d + stops.length) % stops.length]);
      }
      // The nearest one that way. Left and right stay in the row, and go on to
      // the next or previous one at its end.
      function toward(dx, dy) {
        const me = stops.find((p) => selected ? p.t === selected : !p.t && p.id === spot);
        if (!me) return step(1);
        let best = null, least = 1e9;
        for (const p of stops) {
          const ahead = (p.x - me.x) * dx + (p.y - me.y) * dy, off = Math.abs((p.x - me.x) * dy) + Math.abs((p.y - me.y) * dx);
          if (ahead > 4 && (dx ? p.row === me.row && off <= ahead * 3 : true) && ahead + off * 2 < least) { best = p; least = ahead + off * 2; }
        }
        if (best) keyPick(best); else if (dx) step(dx);
      }
      // With Super still down, Hyprland gets the key. Its binds pass it on
      // (keys.overview in hypr/keys.lua): "go 3", "send 3", "left", "next".
      Connections {
        target: Hyprland
        function onRawEvent(e) {
          const m = e.name === "custom" && /^datum-overview (\w+) ?(\d?)$/.exec(e.data);
          if (!m) return;
          const n = Number(m[2]);
          if (m[1] === "go") win.goTo(win.wsBase + n);
          else if (m[1] === "send") win.send(n);
          else if (m[1] === "next") win.step(1);
          else win.toward(m[1] === "right" ? 1 : m[1] === "left" ? -1 : 0, m[1] === "down" ? 1 : m[1] === "up" ? -1 : 0);
        }
      }

      // ---- layout ----
      readonly property int margin: Theme.gapXl
      readonly property int gutter: Theme.gapL
      readonly property int cols: sheets.length <= 1 ? 1 : sheets.length <= 4 ? 2 : sheets.length <= 9 ? 3 : 4
      readonly property int rows: Math.ceil(sheets.length / cols)
      readonly property real aspect: (monitors[Hyprland.focusedMonitor?.id]?.w ?? 16) / (monitors[Hyprland.focusedMonitor?.id]?.h ?? 9)
      readonly property real headH: 36                   // Tile.headHeight
      readonly property real top: head.y + head.height + Theme.gapL   // the legend takes the same space below
      readonly property real availW: (width - margin * 2 - gutter * (cols - 1)) / cols
      readonly property int stripH: 40 + Theme.gapL     // the empty workspaces
      readonly property real availH: (height - top - Theme.gapL - margin - stripH - gutter * (rows - 1)) / rows - headH - 2
      readonly property real frameW: Math.floor(Math.min(availW, availH * aspect, cols === 1 ? width * 0.6 : 1e9))
      readonly property real frameH: Math.floor(frameW / aspect)

      MouseArea { anchors.fill: parent; onClicked: root.open = false }

      // Header: OVERVIEW with dashed rules, and the key legend at the bottom.
      Row {
        id: head
        x: win.margin; y: Theme.gapL
        width: win.width - win.margin * 2; height: 18; spacing: 14
        component Dash: Row {
          width: (head.width - title.width - 28) / 2; spacing: 4; clip: true
          anchors.verticalCenter: parent.verticalCenter
          Repeater { model: Math.max(0, Math.ceil(parent.width / 10)); Rectangle { width: 6; height: 2; color: Theme.ink } }
        }
        Dash {}
        Label { id: title; text: "Overview"; size: Theme.sizeHint }
        Dash {}
      }

      Grid {
        id: grid
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.top + Math.round((win.height - win.top - Theme.gapL - win.margin - win.stripH - (win.frameH + win.headH + 2) * win.rows - win.gutter * (win.rows - 1)) / 2)
        columns: win.cols
        columnSpacing: win.gutter; rowSpacing: win.gutter
        Repeater {
          model: win.sheets
          Tile {
            id: frame
            required property var modelData
            readonly property var m: win.monitors[modelData.monitor] ?? { x: 0, y: 0, w: 1920, h: 1080 }
            readonly property real s: win.frameW / m.w
            readonly property bool hot: dropArea.containsDrag
            width: win.frameW + 2
            height: win.frameH + win.headH + 2
            pad: 0
            index: String(modelData.id % 10 || modelData.id).padStart(2, "0")   // dwm style: 1-9 per screen
            title: modelData.windows.length ? modelData.windows.length + (modelData.windows.length === 1 ? " window" : " windows") : "Empty"
            // With two screens, say which one: 1-9 repeat per screen.
            readonly property string monName: Hyprland.monitors.values.length > 1 ? (Hyprland.monitors.values.find((m) => m.id === modelData.monitor)?.name ?? "") : ""
            meta: [modelData.id === win.activeWs ? "Now" : "", monName].filter((x) => x).join(" · ")
            inverse: modelData.id === win.activeWs
            readonly property bool removable: win.count > 1 && win.spaces.some((w) => w.id === modelData.id)
            metaInset: removable ? 42 : 13
            ink: hot ? Theme.signal : Theme.ink

            // Frames rise in one after another when the overview opens
            // (24 ms apart). Frames rebuilt later (a window moved) just appear.
            readonly property bool intro: Date.now() - win.openedAt < 300
            opacity: intro ? 0 : 1
            transform: Translate { id: rise; x: 0.02; y: frame.intro ? Theme.slideOpen : 0.02 }      // 0.02: see Box.qml
            Component.onCompleted: if (intro) introAnim.start()
            SequentialAnimation {
              id: introAnim
              PauseAnimation { duration: Math.max(0, Math.min(8, win.sheets.findIndex((x) => x.id === frame.modelData.id))) * 24 }
              ParallelAnimation {
                Ease { target: frame; property: "opacity"; to: 1 }
                Ease { target: rise; property: "y"; to: 0.02 }
              }
            }
            Cross {
              parent: frame; visible: frame.removable
              x: frame.width - width - 5; y: 4
              wsId: frame.modelData.id; ink: frame.inverse ? Theme.paper : Theme.inkMuted
              Tip { over: parent.children[1]; text: frame.modelData.windows.length ? "Remove. Its windows join " + String(frame.modelData.id % 10 > 1 ? frame.modelData.id % 10 - 1 : 2).padStart(2, "0") : "Remove" }
            }
            Item {
              width: win.frameW; height: win.frameH
              clip: true
              MouseArea { anchors.fill: parent; onClicked: win.goTo(frame.modelData.id) }
              Box { anchors.fill: parent; visible: win.spot === frame.modelData.id; color: "transparent"; line: Theme.focusRing; stroke: Theme.signal }
              DropArea { id: dropArea; anchors.fill: parent; keys: ["datum-window"]; readonly property int wsId: frame.modelData.id }

              Repeater {
                model: frame.modelData.windows
                Item {
                  id: shot
                  required property var modelData
                  readonly property var t: modelData.t
                  readonly property var o: t.lastIpcObject
                  readonly property bool sel: win.selected === t
                  readonly property real k: frame.s * modelData.w / Math.max(1, o.size[0])   // drawn size / real size
                  x: Math.round(modelData.x * frame.s)      // whole, so the corners meet
                  y: Math.round(modelData.y * frame.s)
                  width: Math.max(24, Math.round(modelData.w * frame.s))
                  height: Math.max(18, Math.round(modelData.h * frame.s))
                  opacity: ghost.t === t ? 0.3 : 1

                  Rectangle { anchors.fill: parent; color: Theme.paperRaised }
                  // Drawn at the captured buffer's own size: a window on a
                  // hidden workspace can hold an older, smaller buffer.
                  ScreencopyView {
                    id: cap
                    width: hasContent ? Math.min(parent.width, sourceSize.width * shot.k) : parent.width
                    height: hasContent ? Math.min(parent.height, sourceSize.height * shot.k) : parent.height
                    captureSource: shot.t.wayland
                    live: true
                  }
                  Box {
                    anchors.fill: parent; color: "transparent"
                    line: shot.sel ? Theme.focusRing : Theme.hairline
                    stroke: shot.sel ? Theme.signal : Theme.ink
                  }
                  // Class tab, as on the window decoration.
                  Box {
                    x: 0; y: 0
                    width: tab.width + 12; height: 24
                    color: shot.sel ? Theme.ink : Theme.paper
                    readonly property var app: Compositor.appOf(shot.t)
                    Row {
                      id: tab
                      anchors.centerIn: parent; spacing: 6
                      IconImage { visible: source != ""; anchors.verticalCenter: parent.verticalCenter; implicitSize: 16; mipmap: true; source: parent.parent.app.icon }
                      Label {
                        id: cls; size: Theme.sizeCaption; anchors.verticalCenter: parent.verticalCenter
                        text: tab.parent.app.name || "?"
                        tone: shot.sel ? "paper" : "ink"
                      }
                    }
                  }
                  // Click focuses; a drag past 8 px lifts a ghost that can be
                  // dropped on another frame.
                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    property point start
                    onEntered: win.hover(shot.t, mapToItem(overlay, mouseX, mouseY))
                    onPressed: (e) => start = Qt.point(e.x, e.y)
                    onPositionChanged: (e) => {
                      if (!pressed) { win.hover(shot.t, mapToItem(overlay, e.x, e.y)); return; }
                      const p = mapToItem(overlay, e.x, e.y);
                      if (!ghost.t && pressedButtons & Qt.LeftButton && Math.hypot(e.x - start.x, e.y - start.y) > 8) {
                        // Small, so that the numbers below stay in sight.
                        ghost.width = Math.min(160, shot.width); ghost.height = Math.round(ghost.width * shot.height / shot.width);
                        ghost.label = cls.text; ghost.t = shot.t;
                      }
                      if (ghost.t) { ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2; }
                    }
                    onReleased: (e) => {
                      if (e.button === Qt.MiddleButton) { if (!ghost.t) win.closeWindow(shot.t); return; }
                      if (!ghost.t) { win.focusWindow(shot.t); return; }
                      const to = ghost.Drag.target?.wsId;
                      ghost.Drag.drop();
                      const t = ghost.t; ghost.t = null;
                      if (to > win.wsBase + win.count) win.add();       // dropped on +
                      if (to !== undefined && to !== frame.modelData.id) win.moveTo(t, to);
                    }
                  }
                }
              }
            }
          }
        }
      }

      // The empty workspaces, and + for one more. Each takes a dropped window.
      component Slot: Cell {
        id: slot
        property int wsId: 0
        readonly property bool hot: slotDrop.containsDrag
        readonly property bool sel: win.spot > 0 && win.spot === wsId
        width: 64; height: 40
        kind: "outline"; textSize: Theme.sizeHint
        line: hot || sel ? Theme.focusRing : Theme.hairline
        stroke: hot || sel ? Theme.signal : Theme.ink
        DropArea { id: slotDrop; parent: slot; anchors.fill: parent; keys: ["datum-window"]; readonly property int wsId: slot.wsId }
      }
      Row {
        id: slots
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height - win.margin - win.stripH
        spacing: Theme.gapS
        Repeater {
          model: win.spare
          Slot {
            id: one
            required property var modelData
            wsId: modelData.id
            text: String(modelData.label).padStart(2, "0")
            onClicked: win.goTo(modelData.id)
            Cross { parent: one; anchors { right: parent.right; top: parent.top } z: 2; size: 20; visible: win.count > 1 && (one.hovered || over); wsId: one.wsId }
          }
        }
        Slot { visible: win.count < 9; wsId: win.wsBase + win.count + 1; text: "+"; textSize: Theme.sizeRow; tip: "Add a workspace"; tipKeys: ["+"]; onClicked: win.add() }
        Label { visible: win.count >= 9; height: 40; verticalAlignment: Text.AlignVCenter; leftPadding: Theme.gapS; text: "9 is the most"; caps: false; tone: "muted"; size: Theme.sizeHint }
      }
      // Takes a workspace away.
      component Cross: Rectangle {
        id: cross
        property int wsId: 0
        property int size: 28
        property color ink: Theme.ink
        readonly property bool over: crossMouse.containsMouse
        width: size; height: size
        color: over ? Theme.signal : "transparent"
        PixelIcon { anchors.centerIn: parent; name: "cross"; color: cross.over ? Theme.onSignal : cross.ink }
        MouseArea { id: crossMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Tips.dismiss(); win.remove(cross.wsId); } }
      }

      // Drag layer: the lifted window, an outline with its class.
      Item {
        id: overlay
        anchors.fill: parent
        z: 100
        Item {
          id: ghost
          property var t: null
          property string label: ""
          visible: t !== null
          Drag.active: visible
          Drag.keys: ["datum-window"]
          Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
          Box { anchors.fill: parent; color: Qt.alpha(Theme.paperRaised, 0.5); line: Theme.focusRing; stroke: Theme.signal }
          Label { x: 6; y: 4; text: ghost.label; size: Theme.sizeCaption }
        }
      }

      KeyLegend {
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height - win.margin
        pairs: [["Focus", "↵", () => win.enter()], ["Select", ["◀", "▶", "▲", "▼"], (i) => win.toward([-1, 1, 0, 0][i], [0, 0, -1, 1][i])],
                ["Go to", "1-9"], ["Send window", "⇧ 1-9"], ["Close window", "Q", () => { if (win.selected) win.closeWindow(win.selected); }],
                ["Add workspace", "+", () => win.add()], ["Remove", "-", () => win.removeSelected()]].filter((p) => p[1] === "+" ? win.count < 9 : p[1] === "-" ? win.count > 1 : true).concat([["Close", "Esc", () => root.open = false]])
      }

      Item {
        focus: true
        Keys.onPressed: (e) => {
          // Shift changes the digit's key on most layouts: read the key's place (1 is 10).
          const n = e.nativeScanCode - 9;
          if (e.key === Qt.Key_Escape) root.open = false;
          else if (e.modifiers & Qt.ShiftModifier && n >= 1 && n <= 9) win.send(n);
          else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.enter();
          else if (e.key === Qt.Key_Tab) win.step(1);
          else if (e.key === Qt.Key_Backtab) win.step(-1);
          else if (e.key === Qt.Key_Right) win.toward(1, 0);
          else if (e.key === Qt.Key_Left) win.toward(-1, 0);
          else if (e.key === Qt.Key_Down) win.toward(0, 1);
          else if (e.key === Qt.Key_Up) win.toward(0, -1);
          else if (e.key === Qt.Key_Q) { if (win.selected && !e.isAutoRepeat) win.closeWindow(win.selected); }
          else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) win.add();
          else if (e.key === Qt.Key_Minus) { if (!e.isAutoRepeat) win.removeSelected(); }
          else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) win.goTo(win.wsBase + e.key - Qt.Key_0);
          else return;
          e.accepted = true;
        }
      }
    }
  }
}
