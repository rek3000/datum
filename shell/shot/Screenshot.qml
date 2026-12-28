import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Screenshots, Spectacle style: capture, then an options card (save, save
// as, copy, copy path, annotate, open, new, discard). The image is copied
// to the clipboard as soon as it is taken, like Spectacle's "copy image"
// after-capture setting.
//
// Modes (keys are Spectacle's defaults, hypr/binds.lua):
//   pick     Print          frozen screen with a mode bar: drag a region, or
//                           pick Window, Screen, All; a delay (0, 3, 5, 10 s)
//   region   Meta+Shift+Print
//   window   Meta+Print     the active window
//   cursor   Meta+Ctrl+Print the window under the pointer
//   screen   Alt+Print      the focused monitor
//   all      Shift+Print    every monitor in one image (grim)
//
// Runs as its own short-lived process (screenshot.qml), started by the main
// shell's `screenshot` IPC. Inside the main shell the capture never starts
// under the software renderer once other layer windows exist; a fresh
// process captures reliably and keeps the GPU path out of the main shell.
Scope {
  id: root
  property string mode: ""                 // see above; "" = idle
  property string phase: "idle"            // idle | wait | frozen | result
  property int delay: 0                    // seconds before the capture
  property int left: 0                     // seconds still to wait
  property var at: null                    // cursor mode: the point clicked, else the pointer
  property var rect: null                  // window modes: {x, y, w, h} in layout pixels
  property string temp: ""                 // the capture, in $XDG_RUNTIME_DIR
  readonly property string dir: (Quickshell.env("XDG_PICTURES_DIR") || Quickshell.env("HOME") + "/Pictures") + "/Screenshots"
  readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  readonly property var focusedScreen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]

  signal done()
  function quit() { phase = "idle"; mode = ""; done(); }

  function fileName() { return "Screenshot_" + Qt.formatDateTime(new Date(), "yyyyMMdd_HHmmss") + ".png"; }

  // ---- capture ----
  function start(m) {
    const overlayShown = phase === "frozen" || phase === "result";
    mode = m; rect = null;
    if (m !== "cursor") at = null;
    if (delay > 0 && m !== "pick") { phase = "wait"; left = delay; delay = 0; return; }
    // From the pick overlay: let it unmap first (Hyprland fades layers
    // out), or the next frame still shows the mode bar faintly.
    if (overlayShown) { phase = "wait"; settleTimer.restart(); return; }
    begin();
  }
  Timer { id: settleTimer; interval: 600; onTriggered: root.begin() }
  // The countdown goes away first, so it is not in the picture.
  Timer { interval: 1000; repeat: true; running: root.left > 0; onTriggered: if (--root.left === 0) settleTimer.restart() }
  function begin() {
    if (mode === "all") { phase = "wait"; grimAll.running = true; return; }
    if (mode === "window" || mode === "cursor") { phase = "wait"; findWindow.running = true; return; }
    phase = "frozen";
  }
  // Every monitor in one image: grim composes the outputs the way Hyprland
  // lays them out. Without grim, the focused monitor.
  Process {
    id: grimAll
    command: ["sh", "-c", 'command -v grim >/dev/null && grim "$1" && echo ok', "sh", root.runDir + "/datum-shot.png"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "ok") root.showResult(root.runDir + "/datum-shot.png");
        else { root.mode = "screen"; root.phase = "frozen"; }
      }
    }
  }
  // Window geometry from Hyprland. cursor: the topmost window under the
  // pointer on a visible workspace.
  Process {
    id: findWindow
    command: ["sh", "-c", root.mode === "window"
      ? "hyprctl -j activewindow | jq -c '{x: .at[0], y: .at[1], w: .size[0], h: .size[1]}'"
      : (root.at ? "c='" + JSON.stringify(root.at) + "'" : "c=$(hyprctl -j cursorpos)") + "; ws=$(hyprctl -j monitors | jq '[.[].activeWorkspace.id]'); hyprctl -j clients | jq -c --argjson c \"$c\" --argjson ws \"$ws\" '[.[] | select(.mapped and .hidden == false and (.workspace.id as $w | $ws | index($w)) and $c.x >= .at[0] and $c.x < .at[0] + .size[0] and $c.y >= .at[1] and $c.y < .at[1] + .size[1])] | sort_by(.focusHistoryID) | .[0] | {x: .at[0], y: .at[1], w: .size[0], h: .size[1]}'"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { const r = JSON.parse(text); if (r && r.w > 0) root.rect = r; } catch (e) {}
        if (!root.rect) root.mode = "screen";   // no window there: take the monitor
        root.phase = "frozen";
      }
    }
  }
  readonly property var rectScreen: rect ? (Quickshell.screens.find((s) => rect.x + rect.w / 2 >= s.x && rect.x + rect.w / 2 < s.x + s.width && rect.y + rect.h / 2 >= s.y && rect.y + rect.h / 2 < s.y + s.height) ?? focusedScreen) : null
  readonly property var targets: phase !== "frozen" ? []
    : mode === "pick" || mode === "region" ? Quickshell.screens
    : rect ? [rectScreen] : [focusedScreen]

  // After a capture: write the temp file, copy it, show the options.
  function captured(grab) {
    const path = runDir + "/datum-shot.png";
    if (!grab.saveToFile(path)) { notify("Screenshot failed", "Could not write " + path); quit(); return; }
    showResult(path);
  }
  function showResult(path) {
    temp = path;
    Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
    phase = "result";
  }
  function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-i", temp, title, body]); }

  // ---- actions ----
  function saveTo(path, then) {
    run(["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp "$1" "$2" && echo ok', "sh", temp, path], (out) => {
      if (out.trim() !== "ok") { phase = "result"; notify("Screenshot failed", "Could not write " + path); return; }
      then(path);
    });
  }
  function act(name) {
    const target = dir + "/" + fileName();
    const pretty = (p) => p.replace(Quickshell.env("HOME"), "~");
    if (name === "save") saveTo(target, (p) => { notify("Screenshot saved", pretty(p)); quit(); });
    else if (name === "saveas") {
      phase = "wait";                  // the card would cover the file dialog and hold the keyboard
      run(["sh", "-c", 'kdialog --getsavefilename "$1" "image/png" 2>/dev/null || zenity --file-selection --save --filename="$1" 2>/dev/null', "sh", target], (out) => {
        const p = out.trim();
        if (p) saveTo(p, (q) => { notify("Screenshot saved", pretty(q)); quit(); });
        else phase = "result";
      });
    }
    else if (name === "copy") { Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", temp]); quit(); }
    else if (name === "copypath") saveTo(target, (p) => { Quickshell.execDetached(["wl-copy", p]); notify("Screenshot saved", pretty(p) + " · path copied"); quit(); });
    else if (name === "annotate") saveTo(target, (p) => { Quickshell.execDetached(["spectacle", "--edit-existing", p]); quit(); });
    else if (name === "open") saveTo(target, (p) => { Quickshell.execDetached(["xdg-open", p]); quit(); });
    else if (name === "new") { temp = ""; start("pick"); }
    else if (name === "discard") quit();
  }
  // One process at a time is enough: each action ends the run.
  property var pending: null
  // Scripts and tests: `qs -p shell/screenshot.qml ipc call shot act save`.
  IpcHandler { target: "shot"; function act(name: string): void { if (root.phase === "result") root.act(name); } }
  function run(cmd, cb) { pending = cb; runner.command = cmd; runner.running = true; }
  Process { id: runner; stdout: StdioCollector { onStreamFinished: { const cb = root.pending; root.pending = null; if (cb) cb(text); } } }

  // ---- frozen overlays ----
  Variants {
    model: root.targets
    PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-screenshot"
      WlrLayershell.keyboardFocus: root.mode === "pick" || root.mode === "region" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      color: "transparent"
      readonly property bool interactive: root.mode === "pick" || root.mode === "region"

      // Frozen copy of this screen, taken before anything is drawn on top. A
      // capture shrinks this frame to the selection and grabs it; the copy
      // stays in place behind it.
      Item {
        id: crop
        width: win.width; height: win.height
        clip: true
        ScreencopyView {
          id: view
          x: -crop.x; y: -crop.y
          width: win.width; height: win.height
          captureSource: win.modelData
          live: !hasContent
          onHasContentChanged: if (hasContent && !win.interactive) Qt.callLater(win.auto)
        }
      }
      // Screen and window modes crop at once, no UI.
      function auto() {
        if (!root.rect) { capture(0, 0, width, height); return; }
        const x = Math.max(0, root.rect.x - modelData.x), y = Math.max(0, root.rect.y - modelData.y);
        capture(x, y, Math.min(width - x, root.rect.w), Math.min(height - y, root.rect.h));
      }

      // The window's own pixel scale: the screen reports 2 for 125 %.
      readonly property real k: devicePixelRatio || 1
      // Whole screen pixels, so the picture is a copy and not a resized one.
      function capture(x, y, w, h) {
        const x0 = Math.round(x * k), y0 = Math.round(y * k);
        crop.x = x0 / k; crop.y = y0 / k;
        crop.width = (Math.round((x + w) * k) - x0) / k; crop.height = (Math.round((y + h) * k) - y0) / k;
        crop.grabToImage((r) => root.captured(r));
      }
      // A mode picked from the bar: crop the frozen frame (no delay), or
      // start over after the delay so the screen can change first.
      // UNDER POINTER was clicked: the next click says which window.
      property bool aim: false
      function pick(m) {
        if (root.delay > 0) { root.start(m); return; }
        aim = false;
        if (m === "screen") capture(0, 0, width, height);
        else root.start(m);
      }

      // ---- region selection and the mode bar ----
      Item {
        anchors.fill: parent
        visible: win.interactive
        opacity: view.hasContent ? 1 : 0   // drawn before the copy arrives, the bar would be in it
        focus: true
        Keys.onEscapePressed: root.quit()
        // Enter with no selection takes the whole screen.
        Keys.onReturnPressed: sel.w > 0 ? win.capture(sel.x, sel.y, sel.w, sel.h) : win.capture(0, 0, width, height)
        Keys.onPressed: (e) => {
          Tips.dismiss();
          if (e.key === Qt.Key_W) win.pick("window");
          else if (e.key === Qt.Key_S) win.pick("screen");
          else if (e.key === Qt.Key_A) win.pick("all");
          else if (e.key === Qt.Key_U) win.pick("cursor");
          else if (e.key === Qt.Key_D) root.delay = [0, 3, 5, 10][([0, 3, 5, 10].indexOf(root.delay) + 1) % 4];
        }

        QtObject { id: sel; property real x0; property real y0; property real x; property real y; property real w; property real h }

        // Dim everything outside the selection.
        Rectangle { x: 0; y: 0; width: parent.width; height: sel.y; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: 0; y: sel.y + sel.h; width: parent.width; height: parent.height - sel.y - sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: 0; y: sel.y; width: sel.x; height: sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: sel.x + sel.w; y: sel.y; width: parent.width - sel.x - sel.w; height: sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Box {
          x: sel.x - 1; y: sel.y - 1; width: sel.w + 2; height: sel.h + 2
          visible: sel.w > 0
          color: "transparent"; stroke: Theme.signal
        }
        Ticks { visible: sel.w > 24; x: sel.x - 5; y: sel.y - 5; width: sel.w + 10; height: sel.h + 10; color: Theme.ink }
        // Size readout, pixel units, under the selection.
        Rectangle {
          visible: sel.w > 0
          x: Math.min(parent.width - width, sel.x); y: Math.min(parent.height - 26, sel.y + sel.h + 6)
          width: dims.implicitWidth + 12; height: 22
          color: Theme.ink
          Label { id: dims; anchors.centerIn: parent; tone: "paper"; size: Theme.sizeCaption
                  text: Math.round(sel.w * win.k) + " × " + Math.round(sel.h * win.k) }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.CrossCursor
          onPressed: (m) => { sel.x0 = m.x; sel.y0 = m.y; sel.x = m.x; sel.y = m.y; sel.w = 0; sel.h = 0; }
          onPositionChanged: (m) => {
            if (win.aim) return;
            sel.x = Math.min(sel.x0, m.x); sel.y = Math.min(sel.y0, m.y);
            sel.w = Math.abs(m.x - sel.x0); sel.h = Math.abs(m.y - sel.y0);
          }
          onReleased: (m) => {
            if (win.aim) { root.at = { x: Math.round(win.modelData.x + m.x), y: Math.round(win.modelData.y + m.y) }; win.pick("cursor"); return; }
            if (sel.w <= 3 || sel.h <= 3) { sel.w = 0; sel.h = 0; return; }
            if (root.delay > 0) { root.start("region"); return; }   // the region is redrawn after the wait
            win.capture(sel.x, sel.y, sel.w, sel.h);
          }
        }

        // Mode bar: the Spectacle mode list and delay, as cells (pick only), and the keys.
        Box {
          visible: sel.w === 0
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height * 0.08
          width: bar.implicitWidth + 24; height: bar.implicitHeight + 24
          color: Theme.paperRaised
          Column {
            id: bar
            anchors.centerIn: parent
            spacing: 8
            Row {
              visible: root.mode === "pick" && !win.aim
              spacing: 4
              Cell { key: "Drag"; text: "REGION"; kind: "inverse"; height: Theme.controlM; interactive: false }
              Cell { key: "W"; text: "WINDOW"; tip: "The window you used last"; kind: "outline"; height: Theme.controlM; onClicked: win.pick("window") }
              Cell { key: "U"; text: "UNDER POINTER"; tip: root.delay > 0 ? "The window under the pointer when the time is up" : "Click any window to take it"; kind: "outline"; height: Theme.controlM; onClicked: root.delay > 0 ? win.pick("cursor") : win.aim = true }
              Cell { key: "S"; text: "SCREEN"; tip: "This whole screen"; kind: "outline"; height: Theme.controlM; onClicked: win.pick("screen") }
              Cell { key: "A"; text: "ALL"; tip: "All screens in one picture"; kind: "outline"; height: Theme.controlM; onClicked: win.pick("all") }
              Item { width: 12; height: 1 }
              Cell { key: "D"; text: "DELAY " + root.delay + " S"; tip: "Wait before the picture · click to change"; kind: root.delay > 0 ? "inverse" : "outline"; height: Theme.controlM
                     onClicked: root.delay = [0, 3, 5, 10][([0, 3, 5, 10].indexOf(root.delay) + 1) % 4] }
            }
            KeyLegend { anchors.horizontalCenter: parent.horizontalCenter; pairs: win.aim ? [["Choose a window", "Click"], ["Cancel", "Esc", () => root.quit()]]
                : (root.mode === "region" ? [["Region", "Drag"]] : []).concat([["Whole screen", "↵", () => win.capture(0, 0, win.width, win.height)], ["Cancel", "Esc", () => root.quit()]]) }
          }
        }
      }
    }
  }

  // ---- countdown ----
  LazyLoader {
    active: root.left > 0
    PanelWindow {
      screen: root.focusedScreen
      anchors { bottom: true; right: true }
      margins { bottom: Theme.gapL; right: Theme.gapL }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-screenshot-wait"
      mask: Region {}                  // clicks go through
      implicitWidth: wait.implicitWidth + 2 * Theme.gapM; implicitHeight: Theme.controlL
      color: Theme.paperRaised
      Box { anchors.fill: parent; color: "transparent" }
      Label { id: wait; anchors.centerIn: parent; text: "Screenshot in " + root.left + " s" }
    }
  }

  // ---- options card ----
  LazyLoader {
    active: root.phase === "result"
    PanelWindow {
      id: res
      screen: root.focusedScreen
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-screenshot-result"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Qt.alpha(Theme.paper, 0.6)

      readonly property var actions: [
        { id: "save", label: "Save", tip: "To " + root.dir.replace(Quickshell.env("HOME"), "~"), key: "Ctrl+S" },
        { id: "saveas", label: "Save as…", key: "Ctrl+Shift+S" },
        { id: "copy", label: "Copy image", key: "Ctrl+C" },
        { id: "copypath", label: "Copy path", tip: "Saves the picture and copies where it is", key: "Ctrl+Shift+C" },
        "-",
        { id: "annotate", label: "Annotate", tip: "Saves the picture, then you can draw on it", key: "Ctrl+E" },
        { id: "open", label: "Open", tip: "Saves the picture and shows it", key: "Ctrl+O" },
        "-",
        { id: "new", label: "New screenshot", key: "Ctrl+N" },
        { id: "discard", label: "Discard", key: "Esc" },
      ]
      MouseArea { anchors.fill: parent }   // clicks outside the card do nothing

      Box {
        id: card
        anchors.centerIn: parent
        width: 760; height: head.height + body.height
        color: Theme.paperRaised
        focus: true
        Keys.onEscapePressed: root.act("discard")
        Keys.onPressed: (e) => {
          const ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier;
          if (!ctrl) return;
          const a = ({ [Qt.Key_S]: shift ? "saveas" : "save", [Qt.Key_C]: shift ? "copypath" : "copy",
                       [Qt.Key_E]: "annotate", [Qt.Key_O]: "open", [Qt.Key_N]: "new" })[e.key];
          if (a) { root.act(a); e.accepted = true; }
        }
        Item {
          id: head
          width: parent.width; height: 36
          Label { x: Theme.gapM; height: parent.height; text: "Screenshot / " + prev.sourceSize.width + " × " + prev.sourceSize.height; size: Theme.sizeCaption; strong: true }
          Label { anchors.right: parent.right; anchors.rightMargin: Theme.gapM; height: parent.height; text: "Copied to clipboard"; tone: "muted"; size: Theme.sizeCaption }
          Rule { anchors.bottom: parent.bottom; width: parent.width }
        }
        Item {
          id: body
          y: head.height; width: parent.width; height: 320
          // Preview, fitted, inside open corner ticks.
          Item {
            id: pv
            x: 16; y: 16; width: 460; height: parent.height - 32
            Ticks { anchors.fill: parent }
            Image {
              id: prev
              anchors.fill: parent; anchors.margins: 10
              source: root.temp ? "file://" + root.temp : ""
              fillMode: Image.PreserveAspectFit
              cache: false; asynchronous: true; smooth: true
            }
          }
          Rule { x: pv.x + pv.width + 16; vertical: true; height: parent.height; faint: true }
          MenuList {
            id: menu
            x: pv.x + pv.width + 32; y: 16
            width: parent.width - x - 16
            focus: true
            model: res.actions
            currentIndex: 0
            onActivated: (i) => root.act(res.actions[i].id)
          }
        }
      }
    }
  }
}
