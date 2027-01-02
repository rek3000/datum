import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"
import "../drawings"
import "../drawings/art.js" as Art

// Session menu, centered on the focused monitor: five large buttons in two
// groups, "Apps stay open" and "Closes N windows" (the real count). Arrows
// and Enter, or one letter, pick a button. Open with Super+Escape,
// a click on the DATUM mark, or `qs -c datum ipc call session toggle`.
// Anything that closes your apps turns red and needs a second press within
// 3 s; the bar in the button shows the time left.
// The header opens Settings (,) and the Help page (?, Help.qml).
Scope {
  id: root
  // Set Ui.sessionOpen, never this: a write here would cut it off from Ui.
  readonly property bool open: Ui.sessionOpen
  property int armed: -1
  property bool help: false           // the Help page shows in place of the buttons
  function settings() { Ui.sessionOpen = false; Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings"]); }
  onHelpChanged: armed = -1

  property int current: 0
  onCurrentChanged: if (current !== armed) armed = -1

  // act is also the name of the picture (art.js).
  readonly property var items: [
    { label: "Lock", key: "L", act: "lock" },
    { label: "Suspend", key: "S", act: "suspend" },
    { label: "Log out", key: "O", act: "logout", confirm: true },
    { label: "Reboot", key: "R", act: "reboot", confirm: true },
    { label: "Shut down", key: "P", act: "poweroff", confirm: true },
  ]
  function step(d) { current = (current + d + items.length) % items.length; }
  function press(i) { current = i; activate(i); }

  function toggle() { Ui.sessionOpen = !open; }
  onOpenChanged: { armed = -1; current = 0; if (!open) help = false; }

  function activate(i) {
    const it = items[i];
    if (it.confirm && armed !== i) { armed = i; disarm.restart(); return; }
    if (it.confirm) Sounds.play("confirm");
    Ui.sessionOpen = false;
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
    function open(): void { Ui.sessionOpen = true; }
    function help(): void { Ui.sessionOpen = true; root.help = true; }
    function close(): void { Ui.sessionOpen = false; }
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

      MouseArea { anchors.fill: parent; onClicked: Ui.sessionOpen = false }

      Box {
        id: box
        anchors.centerIn: parent
        width: 772
        height: col.implicitHeight + 2
        color: Theme.paperRaised; line: Theme.hairline
        Corners { anchors.fill: parent; anchors.margins: 4; pitch: 4; color: Theme.inkMuted; opacity: 0.75 }
        MouseArea { anchors.fill: parent }   // swallow clicks inside
        // Open: fade plus 8 px rise.
        opacity: 0
        transform: Translate { id: rise; y: Theme.slideOpen }
        Component.onCompleted: openAnim.start()
        ParallelAnimation {
          id: openAnim
          Ease { target: box; property: "opacity"; to: 1 }
          Ease { target: rise; property: "y"; to: 0 }
        }

        focus: true
        Keys.onPressed: (e) => {
          const i = root.items.findIndex((it) => it.key === e.text.toUpperCase());
          if (e.isAutoRepeat) { /* a held key never confirms */ }
          else if (e.text === "?") root.help = !root.help;
          else if (e.text === ",") root.settings();
          // On the Help page the session keys do nothing, so R cannot reboot.
          else if (root.help) { if (e.key === Qt.Key_Escape) root.help = false; else if (!helpPage.item?.press(e.text.toUpperCase())) return; }
          else if (e.key === Qt.Key_Escape) Ui.sessionOpen = false;
          else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.step(-1);
          else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.step(1);
          else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.activate(root.current);
          else if (i >= 0 && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) root.press(i);
          else return;
          e.accepted = true;
        }

        component Tab: Rectangle {
          id: tab
          required property int index
          readonly property var it: root.items[index]
          readonly property bool on: root.current === index
          readonly property bool hot: root.armed === index
          readonly property color ink: hot ? Theme.signalInk : Theme.ink
          width: 138; height: 132
          color: hot ? Theme.signal : on ? Qt.tint(Theme.well, Theme.inkFaint) : Theme.track
          Lit { visible: tab.on && !tab.hot }
          Dots { x: 12; y: 22; pitch: 3.2; rows: Art.scene(tab.it.act); color: tab.ink }
          KeyCap { anchors.right: parent.right; anchors.rightMargin: 12; y: 12; text: tab.it.key; ink: tab.ink }
          Column {
            x: 12; width: parent.width - 24
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            spacing: 8
            Text {
              text: tab.hot ? "Press again" : tab.it.label
              color: tab.ink
              font.family: Theme.sans; font.pixelSize: Theme.sizeRow; font.weight: Font.Medium
              renderType: Text.NativeRendering
            }
            // Time left to confirm.
            Rectangle {
              visible: tab.hot
              height: 3; color: Theme.signalInk
              NumberAnimation on width { running: tab.hot; from: tab.width - 24; to: 0; duration: disarm.interval }
            }
          }
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            // Real movement only: a menu that opens under the pointer keeps Lock.
            onPositionChanged: root.current = tab.index
            onClicked: root.press(tab.index)
          }
        }

        Column {
          id: col
          x: 1; y: 1
          width: parent.width - 2
          Item {
            width: parent.width; height: 44
            Row {
              x: Theme.gapM; height: parent.height; spacing: Theme.gapM
              Label { height: parent.height; text: root.help ? "Help" : "Session"; strong: true }
              Label { visible: !root.help; height: parent.height; text: "Up " + System.uptime; tone: "muted" }
            }
            Row {
              anchors.right: parent.right; anchors.rightMargin: Theme.gapM; anchors.verticalCenter: parent.verticalCenter
              spacing: 8
              Button { key: ","; text: "Settings"; onClicked: root.settings() }
              Button { key: "?"; text: "Help"; primary: root.help; onClicked: root.help = !root.help }
            }
          }
          Loader { id: helpPage; active: root.help; visible: active; width: parent.width; sourceComponent: Help { onDone: Ui.sessionOpen = false } }
          Item { visible: !root.help; width: 1; height: 14 }
          Row {
            visible: !root.help
            x: Theme.gapM; spacing: 24
            Column {
              spacing: 8
              Label { text: "Apps stay open"; tone: "muted"; size: Theme.sizeLabel }
              Row { spacing: 8; Tab { index: 0 } Tab { index: 1 } }
            }
            Column {
              spacing: 8
              Label {
                readonly property int n: ToplevelManager.toplevels.values.length
                text: n === 0 ? "Ends the session" : "Closes " + n + (n === 1 ? " window" : " windows")
                tone: "muted"
              }
              Row { spacing: 8; Tab { index: 2 } Tab { index: 3 } Tab { index: 4 } }
            }
          }
          Item { visible: !root.help; width: 1; height: 18 }
          Item {
            width: parent.width; height: Theme.controlL
            KeyLegend {
              x: Theme.gapM; anchors.verticalCenter: parent.verticalCenter
              pairs: root.help ? [["Back", "Esc", () => root.help = false]] : [["Select", ["◀", "▶"], (i) => root.step(i ? 1 : -1)], [root.items[root.current].label, "↵", () => root.activate(root.current)], ["Close", "Esc", () => Ui.sessionOpen = false]]
            }
          }
        }
      }
    }
  }
}
