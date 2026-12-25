import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Overview: every workspace in use as a numbered frame on one sheet, like a
// contact sheet (docs/components.md). Windows sit at their real place and
// size as live captures, with the class on a tab (titles are never shown).
// Runs in its own GPU-rendered process (shell/overview.qml), started by
// OverviewLauncher in the shell: Super+W or `qs -c datum ipc call overview
// toggle`. The shell itself renders in software, which cannot draw captures.
//   click or ↵    focus that window
//   click a frame go to that workspace
//   drag a window onto another frame: move it there
//   arrows / Tab  select   1-9 go to workspace   Esc close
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
      // [{ id, monitor, windows: [toplevel] }], workspaces with windows plus the active one.
      readonly property var sheets: {
        const by = {};
        for (const t of Hyprland.toplevels.values) {
          const o = t.lastIpcObject;
          const ws = o?.workspace?.id ?? t.workspace?.id ?? 0;
          if (!o?.at || !o?.size || ws <= 0 || o.hidden) continue;
          (by[ws] = by[ws] ?? { id: ws, monitor: o.monitor ?? 0, windows: [] }).windows.push(t);
        }
        if (!by[activeWs]) by[activeWs] = { id: activeWs, monitor: Hyprland.focusedMonitor?.id ?? 0, windows: [] };
        // Floating windows last, so they draw on top.
        for (const k in by) by[k].windows.sort((a, b) => (a.lastIpcObject?.floating ? 1 : 0) - (b.lastIpcObject?.floating ? 1 : 0));
        return Object.values(by).sort((a, b) => a.id - b.id);
      }
      // Reading order for the keyboard: workspace, then left to right, top to bottom.
      readonly property var order: [].concat(...Array.from(sheets).map((s) => s.windows.slice().sort((a, b) => {
        const p = a.lastIpcObject.at, q = b.lastIpcObject.at;
        return Math.abs(p[1] - q[1]) > 40 ? p[1] - q[1] : p[0] - q[0];
      })))
      property var selected: Hyprland.activeToplevel
      onOrderChanged: if (!order.includes(selected)) selected = order[0] ?? null

      function addr(t) { return "address:0x" + String(t.address).replace(/^0x/, ""); }
      function focusWindow(t) {
        root.open = false;
        Hyprland.dispatch('hl.dsp.focus({ window = "' + addr(t) + '" })');
      }
      function goTo(id) {
        root.open = false;
        Compositor.focusWorkspace(id);
      }
      function moveTo(t, id) {
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + Number(id) + ', window = "' + addr(t) + '", follow = false })');
        refresh.restart();
      }
      Timer { id: refresh; interval: 120; onTriggered: Hyprland.refreshToplevels() }
      function step(d) {
        if (!order.length) return;
        const i = order.indexOf(selected);
        selected = order[(Math.max(0, i) + d + order.length) % order.length];
      }

      // ---- layout ----
      readonly property int margin: Theme.gapXl
      readonly property int gutter: Theme.gapL
      readonly property int cols: sheets.length <= 1 ? 1 : sheets.length <= 4 ? 2 : sheets.length <= 9 ? 3 : 4
      readonly property int rows: Math.ceil(sheets.length / cols)
      readonly property real aspect: (monitors[Hyprland.focusedMonitor?.id]?.w ?? 16) / (monitors[Hyprland.focusedMonitor?.id]?.h ?? 9)
      readonly property real headH: 32
      readonly property real availW: (width - margin * 2 - gutter * (cols - 1)) / cols
      readonly property real availH: (height - Theme.gapXl - 40 - margin - gutter * (rows - 1)) / rows - headH
      readonly property real frameW: Math.min(availW, availH * aspect, cols === 1 ? width * 0.6 : 1e9)
      readonly property real frameH: frameW / aspect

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
        Label { id: title; text: "Overview"; size: 14 }
        Dash {}
      }

      Grid {
        id: grid
        anchors.horizontalCenter: parent.horizontalCenter
        y: head.y + head.height + Theme.gapL + (win.height - head.y - head.height - Theme.gapL - 40 - win.margin - (win.frameH + win.headH) * win.rows - win.gutter * (win.rows - 1)) / 2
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
            ink: hot ? Theme.signal : Theme.ink

            // Frames rise in one after another when the overview opens
            // (24 ms apart). Frames rebuilt later (a window moved) just appear.
            readonly property bool intro: Date.now() - win.openedAt < 300
            opacity: intro ? 0 : 1
            transform: Translate { id: rise; y: frame.intro ? Theme.slideOpen : 0 }
            Component.onCompleted: if (intro) introAnim.start()
            SequentialAnimation {
              id: introAnim
              PauseAnimation { duration: Math.max(0, Math.min(8, win.sheets.findIndex((x) => x.id === frame.modelData.id))) * 24 }
              ParallelAnimation {
                Ease { target: frame; property: "opacity"; to: 1 }
                Ease { target: rise; property: "y"; to: 0 }
              }
            }
            Item {
              width: win.frameW; height: win.frameH
              clip: true
              MouseArea { anchors.fill: parent; onClicked: win.goTo(frame.modelData.id) }
              DropArea { id: dropArea; anchors.fill: parent; keys: ["datum-window"]; readonly property int wsId: frame.modelData.id }

              Repeater {
                model: frame.modelData.windows
                Item {
                  id: shot
                  required property var modelData
                  readonly property var o: modelData.lastIpcObject
                  readonly property bool sel: win.selected === modelData
                  x: (o.at[0] - frame.m.x) * frame.s
                  y: (o.at[1] - frame.m.y) * frame.s
                  width: Math.max(24, o.size[0] * frame.s)
                  height: Math.max(18, o.size[1] * frame.s)
                  opacity: ghost.t === modelData ? 0.3 : 1

                  Rectangle { anchors.fill: parent; color: Theme.paperRaised }
                  // Drawn at the captured buffer's own size: a window on a
                  // hidden workspace can hold an older, smaller buffer.
                  ScreencopyView {
                    id: cap
                    width: hasContent ? Math.min(parent.width, sourceSize.width * frame.s) : parent.width
                    height: hasContent ? Math.min(parent.height, sourceSize.height * frame.s) : parent.height
                    captureSource: shot.modelData.wayland
                    live: true
                  }
                  Rectangle {
                    anchors.fill: parent; color: "transparent"
                    border.width: shot.sel ? Theme.focusRing : Theme.hairline
                    border.color: shot.sel ? Theme.signal : Theme.ink
                  }
                  // Class tab, as on the window decoration.
                  Rectangle {
                    x: 0; y: 0
                    width: cls.implicitWidth + 12; height: 16
                    color: shot.sel ? Theme.ink : Theme.paper
                    border.width: Theme.hairline; border.color: Theme.ink
                    Label {
                      id: cls; anchors.centerIn: parent; size: Theme.sizeCaption
                      text: (shot.o.class || shot.o.initialClass || "?").replace(/^.*\./, "")
                      tone: shot.sel ? "paper" : "ink"
                    }
                  }
                  // Click focuses; a drag past 8 px lifts a ghost that can be
                  // dropped on another frame.
                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    property point start
                    onEntered: win.selected = shot.modelData
                    onPressed: (e) => start = Qt.point(e.x, e.y)
                    onPositionChanged: (e) => {
                      if (!pressed) return;
                      const p = mapToItem(overlay, e.x, e.y);
                      if (!ghost.t && Math.hypot(e.x - start.x, e.y - start.y) > 8) {
                        ghost.width = shot.width; ghost.height = shot.height;
                        ghost.label = cls.text; ghost.t = shot.modelData;
                      }
                      if (ghost.t) { ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2; }
                    }
                    onReleased: {
                      if (!ghost.t) { win.focusWindow(shot.modelData); return; }
                      const to = ghost.Drag.target?.wsId;
                      ghost.Drag.drop();
                      const t = ghost.t; ghost.t = null;
                      if (to !== undefined && to !== frame.modelData.id) win.moveTo(t, to);
                    }
                  }
                }
              }
            }
          }
        }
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
          Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.paperRaised, 0.85); border.width: Theme.focusRing; border.color: Theme.signal }
          Label { x: 6; y: 4; text: ghost.label; size: Theme.sizeCaption }
        }
      }

      KeyLegend {
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height - win.margin
        pairs: [["Focus", "↵", () => win.selected ? win.focusWindow(win.selected) : win.goTo(win.activeWs)], ["Select", ["◀", "▶"], (i) => win.step(i ? 1 : -1)],
                ["Workspace", "1-9"], ["Move", "Drag"], ["Close", "Esc", () => root.open = false]]
      }

      Item {
        focus: true
        Keys.onPressed: (e) => {
          if (e.key === Qt.Key_Escape) root.open = false;
          else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (win.selected) win.focusWindow(win.selected); else win.goTo(win.activeWs); }
          else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_Tab) win.step(1);
          else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) win.step(-1);
          else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) win.goTo(Math.floor(win.activeWs / 10) * 10 + e.key - Qt.Key_0);   // this screen's N
          else return;
          e.accepted = true;
        }
      }
    }
  }
}
