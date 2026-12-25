import QtQuick
import Quickshell.Io
import "../theme"
import "../primitives"
import "../services"
import "../panels"

// Ruled full-width bar: mark and workspaces | window title | status and clock.
Rectangle {
  id: root
  property bool showTray: false
  property var screen: null           // the bar's screen, for its own workspaces
  implicitHeight: Theme.barHeight
  color: Theme.paper

  component Sep: Rectangle { width: 1; height: 14; color: Theme.inkFaint; anchors.verticalCenter: parent?.verticalCenter }
  // key/value readout. Clickable ones open their panel; wheel is optional.
  component Readout: Item {
    id: ro
    property string key; property string value
    property string icon: ""          // pixel icon name; replaces the key text
    property string valueTone: "ink"
    property string history: ""       // "net" | "battery": hover shows recent values
    signal clicked()
    signal wheel(int steps)
    implicitWidth: kv.implicitWidth; implicitHeight: kv.implicitHeight
    anchors.verticalCenter: parent?.verticalCenter
    Row {
      id: kv
      spacing: 6
      PixelIcon { visible: ro.icon !== ""; name: ro.icon; anchors.verticalCenter: parent.verticalCenter; color: ro.valueTone === "signal" ? Theme.signal : Theme.ink }
      Label { visible: ro.icon === ""; text: ro.key; tone: "muted" }
      Label { text: ro.value; tone: ro.valueTone; transform: Settle { value: ro.value } }
    }
    MouseArea {
      anchors.fill: parent; anchors.margins: -5
      cursorShape: Qt.PointingHandCursor
      hoverEnabled: ro.history !== ""
      onEntered: tip.hover(ro.history, ro)
      onExited: tip.leave()
      onClicked: { tip.leave(); ro.clicked(); }
      onWheel: (w) => ro.wheel(w.angleDelta.y > 0 ? 1 : -1)
    }
  }
  // Wraps a row of items in one click target.
  component Clickable: Item {
    id: ck
    default property alias items: rowIn.data
    signal clicked()
    implicitWidth: rowIn.implicitWidth; implicitHeight: rowIn.implicitHeight
    anchors.verticalCenter: parent?.verticalCenter
    Row { id: rowIn; spacing: 14 }
    MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: ck.clicked() }
  }
  // `qs -c datum ipc call panel toggle network|audio|calendar|brightness|display|battery` (primary bar).
  IpcHandler {
    id: panelIpc
    target: "panel"
    enabled: root.showTray
    function toggle(name: string): void {
      const p = ({ network: [netPanel, net], audio: [audioPanel, vol], calendar: [calPanel, clock], brightness: [briPanel, bri], display: [dispPanel, bri], battery: [batPanel, bat] })[name];
      if (p) p[0].toggle(p[1]);
    }
    function status(): string { return JSON.stringify({ network: netPanel.visible, audio: audioPanel.visible, calendar: calPanel.visible, brightness: briPanel.visible, display: dispPanel.visible, battery: batPanel.visible }); }
    function close(): void { netPanel.close(); audioPanel.close(); calPanel.close(); briPanel.close(); dispPanel.close(); batPanel.close(); }
    // Type into an open panel, for scripts and tests: `press battery s`,
    // `press audio 40\n` (\n is Enter), `press calendar ?`.
    function press(name: string, keys: string): void {
      const p = ({ network: netPanel, audio: audioPanel, calendar: calPanel, brightness: briPanel, display: dispPanel, battery: batPanel })[name];
      if (!p?.visible) return;
      for (const ch of keys.replace(/\\n/g, "\n")) {
        const up = ch.toUpperCase();
        const key = ch === "\n" ? Qt.Key_Return : up >= "A" && up <= "Z" ? Qt.Key_A + up.charCodeAt(0) - 65
                  : ch >= "0" && ch <= "9" ? Qt.Key_0 + ch.charCodeAt(0) - 48 : 0;
        p.handleKey({ key, text: ch === "\n" ? "" : ch, accepted: true });
      }
    }
  }
  Connections {
    target: Ui
    enabled: root.showTray
    function onOpenPanel(name) { panelIpc.toggle(name); }
  }
  // Quiet (Ui.quiet): everything but the mark, the workspace number and the
  // time fades out, slowly (4 s) when idle, at once for focus mode.
  property real chrome: Ui.quiet ? 0 : 1
  Behavior on chrome { Ease { duration: Ui.focusMode || !Ui.quiet ? Theme.durDefault : Theme.durDim } }
  NetworkPanel { id: netPanel }
  BrightnessPanel { id: briPanel }
  DisplayPanel { id: dispPanel }
  AudioPanel { id: audioPanel }
  CalendarPanel { id: calPanel }
  BatteryPanel { id: batPanel }
  HistoryTip { id: tip }

  Row {
    anchors { left: parent.left; leftMargin: Theme.gapM; verticalCenter: parent.verticalCenter }
    spacing: 14
    // The mark opens the session menu.
    Clickable {
      onClicked: Ui.sessionOpen = !Ui.sessionOpen
      Mark { anchors.verticalCenter: parent.verticalCenter }
      Label { text: "DATUM"; strong: true; anchors.verticalCenter: parent.verticalCenter; opacity: root.chrome; visible: opacity > 0 }
    }
    Sep { opacity: root.chrome; visible: opacity > 0 }
    Workspaces { screen: root.screen; anchors.verticalCenter: parent.verticalCenter; opacity: root.chrome; visible: opacity > 0 }
    // Quiet: the current workspace number alone, the one red on the bar.
    Cell {
      visible: root.chrome < 1
      opacity: 1 - root.chrome
      anchors.verticalCenter: parent.verticalCenter
      kind: "active"; interactive: false
      text: String(Compositor.workspaceOn(root.screen) % 10 || Compositor.workspaceOn(root.screen)).padStart(2, "0")
    }
  }

  Row {
    anchors.centerIn: parent
    spacing: 10
    visible: Compositor.activeTitle !== "" && opacity > 0
    opacity: root.chrome
    Label { text: "WIN"; tone: "muted"; anchors.baseline: title.baseline }
    Text {
      id: title
      text: Compositor.activeTitle
      width: Math.min(implicitWidth, root.width * 0.36)
      elide: Text.ElideMiddle
      color: Theme.ink
      font.family: Theme.sans
      font.pixelSize: Theme.sizeHint
      renderType: Text.NativeRendering
    }
  }

  Row {
    anchors { right: parent.right; rightMargin: Theme.gapM; verticalCenter: parent.verticalCenter }
    spacing: 14
    Row {
    spacing: 14
    anchors.verticalCenter: parent.verticalCenter
    opacity: root.chrome
    visible: opacity > 0
    Tray { visible: root.showTray; anchors.verticalCenter: parent.verticalCenter }
    Sep { visible: root.showTray }
    Readout { id: net; key: "NET"; icon: Network.summary === "ETH" ? "eth" : Network.summary === "OFF" || Network.summary === "" ? "" : "wifi"; value: Network.summary; history: "net"; onClicked: netPanel.toggle(net) }
    Readout {
      id: vol; key: "VOL"; icon: Audio.muted ? "mute" : "vol"
      value: Audio.muted ? "MUTE" : Audio.volume
      onClicked: audioPanel.toggle(vol)
      onWheel: (s) => Audio.nudge(Audio.sink, 5 * s)
    }
    // Battery value turns signal red when low and not charging.
    // Brightness of the primary screen (DDC/CI or backlight).
    Readout {
      id: bri; key: Night.active ? "NIGHT" : "BRI"; icon: Night.active ? "moon" : "sun"
      value: Brightness.primaryValue >= 0 ? Brightness.primaryValue : "--"
      onClicked: briPanel.toggle(bri)
      onWheel: (s) => Brightness.nudgePrimary(5 * s)
    }
    Readout { id: bat; visible: Power.present; key: Power.charging ? "CHG" : "BAT"; icon: Power.charging ? "" : "bat"; value: Power.percent; valueTone: Power.low ? "signal" : "ink"; history: "battery"; onClicked: batPanel.toggle(bat) }
    // Do not disturb is on: say so, so silence is never a surprise.
    Label { visible: Notifs.quiet; text: "DND"; strong: true; anchors.verticalCenter: parent.verticalCenter }
    Sep {}
    }
    Label { visible: Ui.focusMode; text: "FOCUS"; tone: "muted"; anchors.verticalCenter: parent.verticalCenter }
    Clickable {
      id: clock
      onClicked: calPanel.toggle(clock)
      Row { spacing: 6; anchors.verticalCenter: parent.verticalCenter; opacity: root.chrome; visible: opacity > 0; Label { text: Time.day; tone: "muted" } Label { text: Time.date } }
      Label { text: Time.time; strong: true; anchors.verticalCenter: parent.verticalCenter }
    }
  }

  Rule { anchors.bottom: parent.bottom; width: parent.width }
}
