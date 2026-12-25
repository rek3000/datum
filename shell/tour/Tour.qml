import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// First run: five short steps in the terminal-menu style. Each choice applies
// at once, so the screen behind is the preview. Opens once (settings.json
// tour.done), never over a fullscreen window, and waits until there is none.
// `qs -c datum ipc call tour open` or `:tour` in the launcher replays it.
Scope {
  id: root
  property int step: 0
  readonly property var steps: ["Welcome", "Mode", "Face", "Desktop", "Keys"]

  function finish() { Settings.set("tour.done", true); Ui.tourOpen = false; }
  function go(d) { step = Math.max(0, Math.min(steps.length - 1, step + d)); }
  Connections { target: Ui; function onTourOpenChanged() { if (Ui.tourOpen) root.step = 0; } }

  // First login: a few seconds after start, once nothing is fullscreen.
  Timer {
    interval: 3000; repeat: true
    running: !Settings.value("tour.done") && !Ui.tourOpen
    onTriggered: if (!Compositor.fullscreenFocused) { Ui.tourOpen = true; stop(); }
  }
  IpcHandler {
    target: "tour"
    function open(): void { Ui.tourOpen = true; }
    function close(): void { root.finish(); }
    function next(): void { root.go(1); }
    function status(): string { return JSON.stringify({ open: Ui.tourOpen, step: root.step, done: !!Settings.value("tour.done") }); }
  }

  // Rows of the current step: { label, right, run }.
  readonly property var rows: {
    const on = (b) => b ? "On" : "Off";
    switch (step) {
    case 0: return [{ label: "Begin", right: "→", run: () => go(1) }];
    case 1: return ["light", "dark"].map((m) => ({ label: m === "light" ? "Light" : "Dark", right: Theme.themeName === m ? "In use" : "",
                                                  run: () => Quickshell.execDetached(["datum", "mode", m]) }));
    case 2: return [["geist", "Geist"], ["sometype", "Sometype Mono"]].map((f) => ({ label: f[1], right: Theme.lookFace === f[0] ? "In use" : "",
                                                  run: () => Settings.set("look.face", f[0]) }));
    case 3: return [["desktop.clock", "Time"], ["desktop.sun", "Sun line"], ["desktop.system", "System line"],
                    ["desktop.media", "Now playing"], ["desktop.numeral", "Workspace numeral"]]
                    .map((t) => ({ label: t[1], right: on(Settings.value(t[0])), run: () => Settings.set(t[0], !Settings.value(t[0])) }));
    default: return [{ label: "Finish", right: "↵", run: () => finish() }];
    }
  }
  readonly property var copy: [
    ["DATUM", "A desktop that reads like an instrument. Five steps. Every choice applies at once and can change later in Settings."],
    ["Mode", "Light or dark. Nothing in between."],
    ["Face", "The face for big numbers: the clock, the lock screen, page titles."],
    ["Desktop", "What the desktop shows. Real values only."],
    ["Keys", "Most things answer the keyboard."],
  ]
  readonly property var keys: [["Launcher", "Super+R"], ["Overview", "Super+Tab"], ["Clipboard", "Super+Shift+V"],
                               ["Panel keys", "?"], ["Set a value", ":vol 40"], ["Focus mode", ":focus"]]

  LazyLoader {
    active: Ui.tourOpen
    PanelWindow {
      screen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-tour"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Qt.alpha(Theme.paper, 0.6)

      Rectangle {
        id: box
        anchors.centerIn: parent
        width: 520
        height: col.implicitHeight + 36
        color: Theme.paperRaised
        border.width: Theme.hairline
        border.color: Theme.ink
        opacity: 0
        transform: Translate { id: rise; y: Theme.slideOpen }
        Component.onCompleted: openAnim.start()
        ParallelAnimation {
          id: openAnim
          Ease { target: box; property: "opacity"; to: 1 }
          Ease { target: rise; property: "y"; to: 0 }
        }

        Column {
          id: col
          x: 22; y: 18
          width: parent.width - 44
          spacing: 14

          // FIRST RUN ......... 02 / 05, then a step track (filled up to now).
          Item {
            width: parent.width; height: 14
            Label { text: "First run / " + root.steps[root.step]; size: Theme.sizeCaption }
            Label { anchors.right: parent.right; text: String(root.step + 1).padStart(2, "0") + " / " + String(root.steps.length).padStart(2, "0"); size: Theme.sizeCaption; tone: "muted" }
          }
          Row {
            width: parent.width; spacing: 4
            Repeater {
              model: root.steps.length
              Rectangle {
                required property int index
                width: (col.width - 4 * (root.steps.length - 1)) / root.steps.length; height: 4
                color: index <= root.step ? Theme.ink : "transparent"
                border.width: index <= root.step ? 0 : Theme.hairline; border.color: Theme.inkFaint
                Behavior on color { ColorAnimation { duration: Theme.durDefault } }
              }
            }
          }

          Text {
            text: root.copy[root.step][0]
            color: Theme.ink
            font.family: root.step === 2 ? Theme.display : Theme.sans
            font.pixelSize: Theme.sizePage; font.weight: Font.Medium
            renderType: Text.NativeRendering
          }
          Text {
            width: parent.width
            text: root.copy[root.step][1]
            color: Theme.inkMuted
            wrapMode: Text.Wrap
            font.family: Theme.sans; font.pixelSize: Theme.sizeRow
            renderType: Text.NativeRendering
          }
          // Face step: the numbers in the chosen face.
          Text {
            visible: root.step === 2
            text: Time.time
            color: Theme.ink
            font.family: Theme.display; font.pixelSize: 72; font.weight: Font.Medium
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
          }
          // Keys step: what to press.
          Grid {
            visible: root.step === 4
            columns: 2; columnSpacing: 24; rowSpacing: 6
            Repeater {
              model: root.keys
              Row {
                required property var modelData
                width: (col.width - 24) / 2
                Label { width: parent.width - keyL.width; text: modelData[0]; tone: "muted" }
                Label { id: keyL; text: modelData[1]; strong: true }
              }
            }
          }

          Rule { width: parent.width }
          MenuList {
            id: menu
            width: parent.width
            textSize: 12
            focus: true
            currentIndex: 0
            model: root.rows.map((r) => ({ label: r.label, right: r.right }))
            onActivated: (i) => root.rows[i].run()
            Keys.onEscapePressed: root.finish()
            Keys.onPressed: (e) => {
              if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { root.go(1); e.accepted = true; }
              else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { root.go(-1); e.accepted = true; }
            }
            Connections { target: root; function onStepChanged() { menu.currentIndex = 0; } }
          }
          Rule { width: parent.width; faint: true }
          KeyLegend { pairs: [["Select", "▲ ▼"], ["Choose", "↵"], ["Step", "◀ ▶"], ["Skip", "Esc"]] }
        }
      }
    }
  }
}
