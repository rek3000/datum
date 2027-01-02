import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "../primitives"
import "../services"
import "../panels"

// The bar: mark and workspaces | window title | status and clock.
Rectangle {
  id: root
  property bool showTray: false
  property var screen: null           // the bar's screen, for its own workspaces
  implicitHeight: Theme.barHeight
  implicitWidth: Theme.barWidth

  color: Theme.barStyle.floating ? "transparent" : Theme.paper
  readonly property bool fl: Theme.barStyle.floating
  readonly property int itemH: fl ? 32 : Theme.barHeight
  // A quiet seam along the bar edge in the solid shape.
  Rule { visible: !root.fl && !Theme.barStyle.left; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
  Rule { visible: !root.fl && Theme.barStyle.left; vertical: true; anchors { top: parent.top; bottom: parent.bottom; right: parent.right } }

  component Sep: Rule { height: 14; vertical: true; anchors.verticalCenter: parent?.verticalCenter }
  // key/value readout. Clickable ones open their panel; wheel is optional.
  component Readout: Item {
    id: ro
    property string key; property string value
    property string icon: ""          // pixel icon name; replaces the key text
    property real level: 1            // how full the battery icon is
    property bool figure: icon === "" // show the value beside the icon
    property string valueTone: "ink"
    property string history: ""       // "net" | "battery": hover shows recent values
    property string say: ""           // hover tip
    signal clicked()
    signal wheel(int steps)
    // As tall as the bar, so the screen edge is part of the target.
    implicitWidth: kv.implicitWidth; implicitHeight: root.itemH
    anchors.verticalCenter: parent?.verticalCenter
    // Hover: a tint that rounds like the pill in the floating shape, a flat
    // band in the bar. Open: a 2 px ink underline.
    Rectangle {
      anchors.fill: roMouse; anchors.leftMargin: root.fl ? -1 : 0; anchors.rightMargin: root.fl ? -1 : 0
      anchors.topMargin: root.fl ? 4 : 7; anchors.bottomMargin: root.fl ? 4 : 8
      radius: root.fl ? height / 2 : 0
      visible: roMouse.containsMouse && root.opener !== ro; color: Theme.inkFaint
    }
    Rule {
      anchors { left: parent.left; right: parent.right; bottom: roMouse.bottom }
      anchors.leftMargin: 2; anchors.rightMargin: 2; anchors.bottomMargin: root.fl ? 3 : 6
      weight: 2; color: Theme.ink; visible: root.opener === ro
    }
    Row {
      id: kv
      anchors.verticalCenter: parent.verticalCenter
      spacing: 7
      PixelIcon { visible: ro.icon !== ""; name: ro.icon; level: ro.level; px: 1.5; anchors.verticalCenter: parent.verticalCenter; color: ro.valueTone === "signal" ? Theme.signal : Theme.ink }
      Label { visible: ro.icon === ""; text: ro.key; tone: "muted"; size: Theme.sizeHint }
      // Only the digits that change move (Digits); the Label lends its font.
      Label { id: roFont; visible: false; tone: ro.valueTone; size: Theme.sizeHint }
      Digits { visible: ro.figure; text: ro.value; font: roFont.font; color: roFont.color; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
      id: roMouse
      anchors.fill: parent; anchors.leftMargin: -7; anchors.rightMargin: -7
      cursorShape: Qt.PointingHandCursor
      hoverEnabled: true
      onEntered: if (ro.history !== "" && !root.openPanel) tip.hover(ro.history, ro)
      onExited: tip.leave(ro)
      onClicked: { Tips.dismiss(); ro.clicked(); }
      onWheel: (w) => { Tips.dismiss(); ro.wheel(w.angleDelta.y > 0 ? 1 : -1); }
    }
    BarTip { target: ro; over: roMouse; say: ro.say }
  }
  // Tips on the bar; none while a panel hangs there.
  component BarTip: Tip { property string say: ""; bar: true; text: root.openPanel ? "" : say }
  readonly property string logoTip: "Lock, log out, power"
  readonly property var logoKeys: Binds.keys("DATUM session menu", "SUPER + Escape")
  readonly property string songTip: [Media.title, Media.artist].filter((s) => s).join(" · ")
  readonly property string volTip: (Audio.muted ? "Volume, muted" : "Volume " + Audio.volume) + " · scroll to change"
  readonly property string briTip: Brightness.primaryValue < 0 ? "This screen has no brightness control"
                                 : "Brightness " + Brightness.primaryValue + (Night.active ? ", night light on" : "") + " · scroll to change"
  // The wheel has no pop-up for brightness, so the number shows for a moment.
  Timer { id: briFigure; interval: 1500 }
  function nudgeBrightness(steps) { Brightness.nudgePrimary(5 * steps); briFigure.restart(); }
  readonly property string dndTip: "Notifications are silent" + ({ "Focus": ": focus mode", "Screen sharing": " while you share the screen",
    "Screens mirrored": " while screens are mirrored", "Fullscreen": " in fullscreen", "Schedule": ": on schedule" }[Notifs.autoReason] ?? "")
  // The same readout stacked for the left bar: icon (or key) over value.
  component VReadout: Item {
    id: vr
    property string key; property string value
    property string icon: ""
    property real level: 1
    property bool figure: icon === ""
    property string valueTone: "ink"
    property string history: ""
    property string say: ""           // hover tip
    signal clicked()
    signal wheel(int steps)
    width: Theme.barWidth; height: figure ? 40 : 32
    Rectangle { anchors.fill: parent; anchors.margins: 3; visible: vrMouse.containsMouse || root.opener === vr; color: root.opener === vr ? Qt.alpha(Theme.ink, 0.18) : Theme.inkFaint }
    Column {
      anchors.centerIn: parent
      spacing: 4
      PixelIcon { visible: vr.icon !== ""; name: vr.icon; level: vr.level; px: 1.5; anchors.horizontalCenter: parent.horizontalCenter; color: vr.valueTone === "signal" ? Theme.signal : Theme.ink }
      Label { visible: vr.icon === ""; text: vr.key; tone: "muted"; size: Theme.sizeCaption; anchors.horizontalCenter: parent.horizontalCenter }
      Label { id: vrFont; visible: false; tone: vr.valueTone; size: Theme.sizeHint }
      Digits { visible: vr.figure; text: vr.value; font: vrFont.font; color: vrFont.color; anchors.horizontalCenter: parent.horizontalCenter }
    }
    MouseArea {
      id: vrMouse
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      hoverEnabled: true
      onEntered: if (vr.history !== "" && !root.openPanel) tip.hover(vr.history, vr)
      onExited: tip.leave(vr)
      onClicked: { Tips.dismiss(); vr.clicked(); }
      onWheel: (w) => { Tips.dismiss(); vr.wheel(w.angleDelta.y > 0 ? 1 : -1); }
    }
    BarTip { target: vr; over: vrMouse; say: vr.say }
  }
  // Wraps a row of items in one click target.
  component Clickable: Item {
    id: ck
    default property alias items: rowIn.data
    property string say: ""           // hover tip
    property var sayKeys: []
    signal clicked()
    implicitWidth: rowIn.implicitWidth; implicitHeight: root.itemH
    anchors.verticalCenter: parent?.verticalCenter
    Rectangle {
      anchors.fill: ckMouse; anchors.leftMargin: root.fl ? -1 : 0; anchors.rightMargin: root.fl ? -1 : 0
      anchors.topMargin: root.fl ? 4 : 7; anchors.bottomMargin: root.fl ? 4 : 8
      radius: root.fl ? height / 2 : 0
      visible: ckMouse.containsMouse && root.opener !== ck; color: Theme.inkFaint
    }
    Rule {
      anchors { left: parent.left; right: parent.right; bottom: ckMouse.bottom }
      anchors.leftMargin: 2; anchors.rightMargin: 2; anchors.bottomMargin: root.fl ? 3 : 6
      weight: 2; color: Theme.ink; visible: root.opener === ck
    }
    Row { id: rowIn; spacing: 14; anchors.verticalCenter: parent.verticalCenter }
    MouseArea { id: ckMouse; anchors.fill: parent; anchors.leftMargin: -7; anchors.rightMargin: -7; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Tips.dismiss(); ck.clicked(); } }
    BarTip { target: ck; over: ckMouse; say: ck.say; keys: ck.sayKeys }
  }
  // `qs -c datum ipc call panel toggle network|audio|calendar|brightness|display|battery` (primary bar).
  IpcHandler {
    id: panelIpc
    target: "panel"
    enabled: root.showTray
    function toggle(name: string): void {
      const L = Theme.barStyle.left;
      const p = ({ network: [netPanel, L ? vNet : net], audio: [audioPanel, L ? vVol : vol], calendar: [calPanel, L ? vClock : clock], brightness: [briPanel, L ? vBri : bri], display: [dispPanel, L ? vBri : bri], battery: [batPanel, L ? vBat : bat] })[name];
      if (p) p[0].toggle(p[1]);
    }
    function status(): string { return JSON.stringify({ network: netPanel.visible, audio: audioPanel.visible, calendar: calPanel.visible, brightness: briPanel.visible, display: dispPanel.visible, battery: batPanel.visible }); }
    function close(): void { netPanel.close(); audioPanel.close(); calPanel.close(); briPanel.close(); dispPanel.close(); batPanel.close(); }
    // Type into an open panel, for scripts and tests: `press battery s`,
    // `press audio m`, `press calendar ?`.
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

  readonly property bool desk: Settings.clockWidget && !Quiet.quiet && Screens.isPrimary(screen) && !!screen && Compositor.appsOn(Compositor.workspaceOn(screen)).length === 0

  // Quiet: only the mark, workspace number and time stay.
  property real chrome: Quiet.quiet ? 0 : 1
  Behavior on chrome { Ease { duration: Quiet.focusMode || !Quiet.quiet ? Theme.durDefault : Theme.durDim } }
  NetworkPanel { id: netPanel }
  BrightnessPanel { id: briPanel }
  DisplayPanel { id: dispPanel }
  AudioPanel { id: audioPanel }
  CalendarPanel { id: calPanel }
  BatteryPanel { id: batPanel }
  HistoryTip { id: tip }


  readonly property var openPanel: [netPanel, briPanel, dispPanel, audioPanel, calPanel, batPanel].find((p) => p.visible && p.opener) ?? null
  readonly property Item opener: openPanel?.opener ?? null

  // The windows have title tabs (`datum decoration tab`), so the bar does not
  // repeat the title. The command reloads the Hyprland config.
  property bool tabs: false
  FileView {
    id: decoration
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/decoration"
    printErrors: false
    onLoaded: root.tabs = text().trim() === "tab"
    onLoadFailed: root.tabs = false
  }
  Connections { target: Compositor; function onConfigReloaded() { decoration.reload(); } }

  // ---- top bar and floating bar ----
  // Floating: two rounded translucent pills, same cells and icons.
  Item {
    anchors.fill: parent
    visible: !Theme.barStyle.left
    // A sibling of the row: a pill inside a Row would make its width a loop.
    component Pill: Item {
      property Item around
      visible: root.fl
      x: around.x - 8; width: around.width + 16
      anchors { verticalCenter: around.verticalCenter }
      height: around.height
      Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.edge }
      Rectangle { anchors.fill: parent; anchors.margins: 1; radius: height / 2; color: Theme.glass }
    }
    Pill { around: leftRow }
    Row {
      id: leftRow
      property bool mid: root.fl
      anchors { left: parent.left; leftMargin: mid ? 12 : Theme.gapM; verticalCenter: parent.verticalCenter }
      spacing: mid ? 6 : Theme.barStyle.spacing
      // The mark opens the session menu.
      Clickable {
        say: root.logoTip; sayKeys: root.logoKeys
        onClicked: Ui.sessionOpen = !Ui.sessionOpen
        PixelIcon { name: "datum"; px: 1.5; anchors.verticalCenter: parent.verticalCenter }
      }
      Sep { opacity: root.chrome; visible: opacity > 0 && !Theme.barStyle.floating }
      Workspaces { tips: !root.openPanel; screen: root.screen; anchors.verticalCenter: parent.verticalCenter; opacity: root.chrome; visible: opacity > 0 }
      // Quiet: the current workspace number alone.
      Cell {
        visible: root.chrome < 1
        opacity: 1 - root.chrome
        anchors.verticalCenter: parent.verticalCenter
        kind: "on"; interactive: false
        text: String(Compositor.workspaceOn(root.screen) % 10 || Compositor.workspaceOn(root.screen))
      }
    }

    // Centred on the screen, and never wider than the space between the rows.
    Text {
      readonly property real room: 2 * (Math.min(root.width / 2 - leftRow.x - leftRow.width, rightRow.x - root.width / 2) - Theme.gapL)
      anchors.centerIn: parent
      visible: !root.tabs && Theme.barStyle.title && text !== "" && opacity > 0 && room > 120
      opacity: root.chrome
      text: Compositor.activeTitle
      BarTip { say: parent.truncated ? parent.text : "" }
      width: Math.max(0, Math.min(implicitWidth, root.width * 0.36, room))
      elide: Text.ElideMiddle
      color: Theme.ink
      font.family: Theme.sans
      font.pixelSize: Theme.sizeBody
      renderType: Text.NativeRendering
    }

    Pill { around: rightRow }
    Row {
      id: rightRow
      anchors { right: parent.right; rightMargin: root.fl ? 12 : Theme.gapM; verticalCenter: parent.verticalCenter }
      spacing: Theme.barStyle.spacing
      Row {
      spacing: 12
      anchors.verticalCenter: parent.verticalCenter
      opacity: root.chrome
      visible: opacity > 0
      Tray { tips: !root.openPanel; visible: root.showTray; anchors.verticalCenter: parent.verticalCenter }
      Sep { visible: root.showTray }
      // Music: only while it plays and for a while after.
      Readout { visible: Media.recent; icon: Media.playing ? "pause" : "play"; say: root.songTip; onClicked: Media.toggle() }
      Readout { id: net; key: "NET"; icon: Network.summary === "ETH" ? "eth" : Network.summary === "OFF" || Network.summary === "" ? "" : "wifi"; value: Network.summary; history: "net"; onClicked: netPanel.toggle(net) }
      Readout {
        id: vol; key: "VOL"; icon: Audio.muted ? "mute" : "vol"
        value: Audio.muted ? "Mute" : Audio.volume
        onClicked: audioPanel.toggle(vol)
        onWheel: (s) => Audio.nudge(Audio.sink, 5 * s)
        say: root.volTip
      }
      // The icon is enough most of the time: hover shows the value. The battery
      // number shows while it discharges, and turns signal red when low.
      // Brightness of the primary screen (DDC/CI or backlight).
      Readout {
        id: bri; key: Night.active ? "NIGHT" : "BRI"; icon: Night.active ? "moon" : "sun"
        value: Brightness.primaryValue >= 0 ? Brightness.primaryValue : "--"
        onClicked: briPanel.toggle(bri)
        onWheel: (s) => root.nudgeBrightness(s)
        figure: icon === "" || briFigure.running
        say: root.briTip
      }
      Readout { id: bat; visible: Power.present; key: Power.charging ? "CHG" : "BAT"; icon: Power.charging ? "charge" : "bat"; level: Power.percent / 100; figure: Power.discharging; value: Power.percent; valueTone: Power.low ? "signal" : "ink"; history: "battery"; onClicked: batPanel.toggle(bat) }
      // Do not disturb is on: say so, so silence is never a surprise.
      Label { visible: Notifs.quiet; text: "Silent"; strong: true; anchors.verticalCenter: parent.verticalCenter; BarTip { say: root.dndTip } }
      Sep {}
      }
      Label { visible: Quiet.focusMode; text: "Focus"; tone: "muted"; anchors.verticalCenter: parent.verticalCenter; BarTip { say: "Focus mode · turn it off in the launcher" } }
      Clickable {
        id: clock
        onClicked: calPanel.toggle(clock)
        Row { spacing: 7; anchors.verticalCenter: parent.verticalCenter; opacity: root.chrome; visible: opacity > 0
          Label { text: Time.day; tone: "muted"; size: Theme.sizeHint }
          Label { text: Time.date; tone: "muted"; size: Theme.sizeHint }
          Label { text: Time.time; strong: true; size: Theme.sizeBody }
          Label { visible: Time.ampm !== ""; text: Time.ampm; tone: "muted"; size: Theme.sizeCaption }
        }
      }
    }
  }

  // ---- left column ----
  Item {
    anchors.fill: parent
    visible: Theme.barStyle.left
    Column {
      id: vTop
      width: parent.width
      topPadding: 14
      spacing: 12
      Item {
        width: parent.width; height: 20
        PixelIcon { name: "datum"; px: 1.5; anchors.centerIn: parent }
        MouseArea { id: vLogo; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Tips.dismiss(); Ui.sessionOpen = !Ui.sessionOpen; } }
        BarTip { over: vLogo; say: root.logoTip; keys: root.logoKeys }
      }
      Workspaces { anchors.horizontalCenter: parent.horizontalCenter; screen: root.screen; vertical: true; tips: !root.openPanel }
    }
    Column {
      anchors.bottom: parent.bottom; anchors.bottomMargin: 12
      width: parent.width
      spacing: 6
      Column {
        width: parent.width
        spacing: 6
        opacity: root.chrome
        visible: opacity > 0
        Tray { tips: !root.openPanel; visible: root.showTray; vertical: true; anchors.horizontalCenter: parent.horizontalCenter }
        VReadout { visible: Media.recent; icon: Media.playing ? "pause" : "play"; say: root.songTip; onClicked: Media.toggle() }
        VReadout { id: vNet; key: "NET"; icon: net.icon; value: net.value; history: "net"; onClicked: netPanel.toggle(vNet) }
        VReadout { id: vVol; key: "VOL"; icon: vol.icon; value: vol.value; onClicked: audioPanel.toggle(vVol); onWheel: (s) => Audio.nudge(Audio.sink, 5 * s); say: root.volTip }
        VReadout { id: vBri; key: bri.key; icon: bri.icon; value: bri.value; onClicked: briPanel.toggle(vBri); onWheel: (s) => root.nudgeBrightness(s); figure: bri.figure; say: root.briTip }
        VReadout { id: vBat; visible: Power.present; key: bat.key; icon: bat.icon; level: bat.level; figure: bat.figure; value: bat.value; valueTone: bat.valueTone; history: "battery"; onClicked: batPanel.toggle(vBat) }
        Label { visible: Notifs.quiet; text: "Silent"; strong: true; anchors.horizontalCenter: parent.horizontalCenter; BarTip { say: root.dndTip } }
      }
      // Clock: hours over minutes, big, then the date.
      Item {
        id: vClock
        width: parent.width; height: root.desk ? 32 : clockCol.height
        PixelIcon { visible: root.desk; name: "calendar"; px: 1.5; anchors.centerIn: parent }
        Column {
          id: clockCol
          visible: !root.desk
          anchors.horizontalCenter: parent.horizontalCenter
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.time.split(":")[0]; color: Theme.ink
            font.family: Theme.sans; font.weight: Font.Medium; font.pixelSize: 24
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.time.split(":")[1]; color: Theme.ink
            font.family: Theme.sans; font.weight: Font.Medium; font.pixelSize: 24
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
          }
          Label { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 4; text: Time.day; tone: "muted"; size: Theme.sizeCaption; opacity: root.chrome }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: calPanel.toggle(vClock) }
      }
    }
  }
}
