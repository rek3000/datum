import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Session menu, centered on the focused monitor. Open with Super+Escape,
// a click on the DATUM mark, or `qs -c datum ipc call session toggle`.
// Anything that closes your apps needs a second ↵ (or click) within 3 s.
Scope {
  id: root
  property alias open: state.open
  QtObject { id: state; property bool open: Ui.sessionOpen; onOpenChanged: Ui.sessionOpen = open }
  property int armed: -1

  readonly property var items: [
    { label: "Lock", act: "lock" },
    { label: "Suspend", act: "suspend" },
    "-",
    { label: "Log out", act: "logout", confirm: true },
    "-",
    { label: "Reboot", act: "reboot", confirm: true },
    { label: "Shut down", act: "poweroff", confirm: true },
  ]

  function toggle() { open = !open; }
  onOpenChanged: armed = -1

  function activate(i) {
    const it = items[i];
    if (it.confirm && armed !== i) { armed = i; disarm.restart(); return; }
    open = false;
    switch (it.act) {
    case "lock": run(["loginctl", "lock-session"]); break;
    case "suspend": run(["systemctl", "suspend"]); break;
    case "logout": run(["hyprctl", "dispatch", "hl.dsp.exit()"]); break;
    case "reboot": run(["systemctl", "reboot"]); break;
    case "poweroff": run(["systemctl", "poweroff"]); break;
    }
  }
  function run(cmd) { proc.command = cmd; proc.running = true; }

  Process { id: proc }
  Timer { id: disarm; interval: 3000; onTriggered: root.armed = -1 }

  IpcHandler {
    target: "session"
    function toggle(): void { root.toggle(); }
    function open(): void { root.open = true; }
    function close(): void { root.open = false; }
  }

  LazyLoader {
    active: root.open
    PanelWindow {
      screen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-session"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Qt.alpha(Theme.paper, 0.6)

      MouseArea { anchors.fill: parent; onClicked: root.open = false }

      Rectangle {
        id: box
        anchors.centerIn: parent
        width: 300
        height: col.implicitHeight + 32
        color: Theme.paperRaised
        border.width: Theme.hairline
        border.color: Theme.ink
        MouseArea { anchors.fill: parent }   // swallow clicks inside
        // Open: fade plus 8 px rise.
        opacity: 0
        transform: Translate { id: rise; y: Theme.slideOpen }
        Component.onCompleted: openAnim.start()
        ParallelAnimation {
          id: openAnim
          NumberAnimation { target: box; property: "opacity"; to: 1; duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized }
          NumberAnimation { target: rise; property: "y"; to: 0; duration: Theme.durDefault; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEmphasized }
        }

        Column {
          id: col
          x: 18; y: 16
          width: parent.width - 36
          spacing: 12
          // ─ ─ SESSION ─ ─  (dashed rules either side)
          Row {
            width: parent.width; spacing: 12
            component Dash: Row {
              width: (col.width - title.width - 24) / 2; spacing: 4; clip: true
              anchors.verticalCenter: parent.verticalCenter
              Repeater { model: 30; Rectangle { width: 6; height: 2; color: Theme.ink } }
            }
            Dash {}
            Label { id: title; text: "Session" }
            Dash {}
          }
          MenuList {
            id: menu
            width: parent.width
            textSize: 12
            focus: true
            signalIndex: root.armed
            currentIndex: 0
            model: root.items.map((it, i) => it === "-" ? "-" : {
              label: it.label,
              right: i === root.armed ? "↵ again" : it.confirm ? "↵↵" : ""
            })
            onCurrentIndexChanged: if (currentIndex !== root.armed) root.armed = -1
            onActivated: (i) => root.activate(i)
            Keys.onEscapePressed: root.open = false
          }
          Rule { width: parent.width }
          KeyLegend { pairs: [["Select", "▲ ▼"], ["Confirm", "↵"], ["Close", "Esc"]] }
        }
      }
    }
  }
}
