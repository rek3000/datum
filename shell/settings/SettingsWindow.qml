import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "../primitives"
import "../services"
import "pages"

// DATUM Settings window: page list and search on the left, the page on the
// right.
FloatingWindow {
  id: root
  title: "DATUM Settings"
  color: Theme.paper
  implicitWidth: 1200
  implicitHeight: 760
  // Fits a 1920 x 1080 screen at 200 %.
  minimumSize: Qt.size(800, 500)
  readonly property bool narrow: width < 1000

  property int current: 0
  signal closeRequested()

  // id, title, summary, file it writes, search keywords, phase, shell panel.
  readonly property var pages: [
    { id: "appearance", group: "THIS PC", title: "Appearance", summary: "Fonts, mode and desktop tiles.", writes: "~/.config/datum/settings.json", keys: "theme mode light dark numeral widgets clock media system desktop look" },
    { id: "displays", title: "Displays", summary: "Arrange screens, mode and scale. Changes wait for APPLY.", writes: "~/.local/state/datum/monitors.lua", keys: "monitor screen resolution refresh scale rotation mirror primary vrr layout" },
    { id: "brightness", title: "Brightness and night", summary: "Screen brightness and the night filter.", writes: "~/.local/state/datum/night.json", keys: "backlight ddc dim night light warm temperature schedule" },
    { id: "sound", title: "Sound", summary: "Devices, volume and apps.", writes: "PipeWire, live", keys: "audio volume speaker microphone output input pipewire mute" },
    { id: "power", title: "Power", summary: "Idle timers, power profile, charge limit and battery warnings.", writes: "~/.config/datum/settings.json", keys: "idle lock suspend dim battery lid profile sleep" },
    { id: "network", group: "CONNECT", title: "Network", summary: "Wi-Fi, cable, tunnels and VPN.", writes: "NetworkManager", keys: "wifi wireless ethernet vpn password" },
    { id: "bluetooth", title: "Bluetooth", summary: "Pair, connect and forget devices.", writes: "BlueZ", keys: "bluetooth pair headphones" },
    { id: "input", group: "CONTROL", title: "Input", summary: "Pointer speed, touchpad and keyboard.", writes: "~/.local/state/datum/hypr-input.lua", keys: "mouse touchpad pointer speed acceleration tap scroll keyboard repeat layout fcitx" },
    { id: "shortcuts", title: "Shortcuts", summary: "Every key bind, with a conflict check.", keys: "keys binds keyboard shortcuts hotkeys" },
    { id: "notifications", group: "SYSTEM", title: "Notifications", summary: "Do not disturb, history and popups per app.", writes: "~/.config/datum/settings.json", keys: "dnd do not disturb popups history quiet" },
    { id: "apps", title: "Default apps", summary: "Apps that open links, files and mail.", writes: "~/.config/mimeapps.list", keys: "browser mime default open with" },
    { id: "startup", title: "Startup", summary: "Apps that start at login.", writes: "~/.local/state/datum/hypr-startup.lua", keys: "autostart login startup" },
    { id: "time", title: "Time and place", summary: "Clock, calendar, time zone and the place for the sun.", writes: "~/.config/datum/settings.json", keys: "clock 12 24 hour date format week start monday sunday week numbers time zone timezone location place latitude longitude sun sunrise sunset" },
    { id: "about", title: "About", summary: "Versions, updates, resources and files.", keys: "version updates upgrade hyprland quickshell kernel gpu memory ram rss shell files about" },
  ]

  // Search index: pages plus individual rows (label jumps to that row).
  readonly property var index: [
    { page: "appearance", label: "Light or dark", keys: "mode theme" },
    { page: "appearance", label: "Text font", keys: "font face typeface sometype geist text" },
    { page: "appearance", label: "Label font", keys: "font face typeface mono numbers buttons" },
    { page: "appearance", label: "Apps follow the mode", keys: "colors theme gtk qt kde ghostty" },
    { page: "appearance", label: "Reduce motion", keys: "animation animations accessibility still slide" },
    { page: "appearance", label: "Workspace numeral", keys: "desktop number background" },
    { page: "appearance", label: "Time", keys: "desktop time clock date widget" },
    { page: "appearance", label: "System", keys: "desktop cpu memory disk temperature widget" },
    { page: "appearance", label: "Sun path", keys: "desktop sunrise sunset daylight widget" },
    { page: "appearance", label: "Grid", keys: "desktop grid crosses drawing board" },
    { page: "appearance", label: "Bar", keys: "bar position top left vertical side column workspace blocks" },
    { page: "appearance", label: "Now playing", keys: "desktop media music widget" },
    { page: "displays", label: "Use this screen", keys: "monitor on off enable disable turn" },
    { page: "displays", label: "Resolution", keys: "mode size pixels" },
    { page: "displays", label: "Refresh rate", keys: "mode hz hertz" },
    { page: "displays", label: "Position", keys: "arrange layout left right above below" },
    { page: "displays", label: "Scale", keys: "zoom interface size hidpi text font bigger larger smaller" },
    { page: "displays", label: "Rotation", keys: "rotate portrait transform" },
    { page: "displays", label: "Variable refresh", keys: "vrr freesync adaptive sync" },
    { page: "displays", label: "Primary", keys: "main screen widgets tray" },
    { page: "displays", label: "Mirror", keys: "duplicate clone projector" },
    { page: "brightness", label: "Night filter", keys: "night light warm blue" },
    { page: "brightness", label: "Schedule", keys: "night time sunset" },
    { page: "brightness", label: "Warmth", keys: "night temperature kelvin" },
    { page: "sound", label: "Volume", keys: "loud speaker output mute" },
    { page: "sound", label: "Interface sounds", keys: "click tick beep ui feedback confirm error" },
    { page: "network", label: "Wi-Fi", keys: "wireless radio join password" },
    { page: "bluetooth", label: "Scan for devices", keys: "pair discover headphones" },
    { page: "time", label: "Clock", keys: "12 24 hour am pm" },
    { page: "time", label: "Date", keys: "format order" },
    { page: "time", label: "Week starts on", keys: "monday sunday calendar" },
    { page: "time", label: "Week numbers", keys: "iso calendar" },
    { page: "time", label: "Time zone", keys: "timezone zone utc" },
    { page: "time", label: "Place", keys: "location city latitude longitude sun" },
    { page: "notifications", label: "Do not disturb", keys: "dnd quiet focus" },
    { page: "notifications", label: "On a schedule", keys: "dnd night time" },
    { page: "notifications", label: "When a window is fullscreen", keys: "dnd games video" },
    { page: "notifications", label: "When the screen is shared", keys: "dnd sharing call" },
    { page: "notifications", label: "When screens are mirrored", keys: "dnd projector" },
    { page: "notifications", label: "History size", keys: "notifications kept" },
    { page: "notifications", label: "Clear history", keys: "notifications delete" },
    { page: "notifications", label: "Send a test", keys: "notifications popup" },
    { page: "input", label: "Tap to click", keys: "touchpad" },
    { page: "input", label: "Natural scroll", keys: "touchpad reverse" },
    { page: "input", label: "Disable while typing", keys: "touchpad palm" },
    { page: "input", label: "Repeat delay", keys: "keyboard key" },
    { page: "input", label: "Repeat rate", keys: "keyboard key speed" },
    { page: "input", label: "Layouts", keys: "keyboard language" },
    { page: "input", label: "Input method", keys: "fcitx language typing" },
    { page: "power", label: "Lock", keys: "idle timeout screen" },
    { page: "power", label: "Dim the screen", keys: "idle dim" },
    { page: "power", label: "Turn screens off", keys: "idle blank" },
    { page: "power", label: "Sleep", keys: "suspend idle" },
    { page: "power", label: "When the lid closes", keys: "laptop sleep" },
    { page: "power", label: "Power profile", keys: "performance balanced power saver" },
    { page: "power", label: "Charge limit", keys: "battery charging threshold stop percent 60 70 80 90 health" },
    { page: "power", label: "Warn when low", keys: "battery low warning" },
    { page: "power", label: "Warn when critical", keys: "battery warning" },
    { page: "apps", label: "Web browser", keys: "default browser http" },
    { page: "apps", label: "File manager", keys: "default folder directory" },
    { page: "apps", label: "Mail", keys: "default email" },
    { page: "apps", label: "Text", keys: "default editor" },
    { page: "apps", label: "Images", keys: "default photo picture viewer" },
    { page: "apps", label: "Video", keys: "default player" },
    { page: "apps", label: "Music", keys: "default audio player" },
    { page: "apps", label: "PDF", keys: "default document reader" },
    { page: "about", label: "DATUM", keys: "version updates upgrade new release" },
    { page: "about", label: "Look for new versions", keys: "updates check daily automatic" },
    { page: "about", label: "Hyprland", keys: "version" },
    { page: "about", label: "GPUs", keys: "graphics card amd" },
  ]

  // Pages that need attention get a red dot in the list (no values there):
  // battery low and draining, no network, keys bound twice, a display
  // change waiting for KEEP, a new DATUM version. Checked every 15 s while the window is open.
  property var alerts: ({})
  readonly property var attention: Object.assign({}, alerts, Displays.pendingConfirm ? { displays: true } : {}, Updates.available ? { about: true } : {})
  Process {
    id: checks
    running: true
    command: ["sh", "-c", `
      low=$1
      for b in /sys/class/power_supply/BAT*; do
        [ -r "$b/capacity" ] || continue
        [ "$(cat $b/status)" = Discharging ] && [ "$(cat $b/capacity)" -le "$low" ] && echo power
        break
      done
      nmcli -t -f STATE general 2>/dev/null | grep -q '^connected' || echo network
      hyprctl binds -j 2>/dev/null | jq -r '.[] | select(.key != "") | "\\(.modmask) \\(.key)"' | sort | uniq -d | grep -q . && echo shortcuts
      true`, "sh", String(Settings.value("power.low"))]
    stdout: StdioCollector { onStreamFinished: { const a = {}; for (const l of text.split("\n")) if (l) a[l] = true; root.alerts = a; } }
  }
  Timer { interval: 15000; running: root.visible; repeat: true; onTriggered: checks.running = true }

  property string query: ""
  readonly property var results: {
    const q = query.trim().toLowerCase();
    if (!q) return [];
    const words = q.split(/\s+/);
    const hit = (s) => words.every((w) => s.toLowerCase().includes(w));
    const out = [];
    for (const p of pages) if (hit(p.title + " " + p.keys)) out.push({ page: p.id, label: p.title, right: "Page" });
    for (const r of index) if (hit(r.label + " " + r.keys)) out.push({ page: r.page, label: r.label, right: pageOf(r.page).title, anchor: r.label });
    return out;
  }
  function pageOf(id) { return pages.find((p) => p.id === id) ?? pages[0]; }
  // Order of the page's group in the list: "01" for LOOK, and so on.
  function groupNo(i) { let n = 0; for (let j = 0; j <= i; j++) if (pages[j].group) n++; return String(n).padStart(2, "0"); }
  function open(id, anchor) {
    const i = pages.findIndex((p) => p.id === id);
    if (i >= 0 && !go(i)) return;
    query = ""; search.text = "";
    if (anchor) Qt.callLater(() => pageLoader.item?.reveal?.(anchor));
    home.forceActiveFocus();
  }
  // Every page change comes through here: a page with unsaved edits stays.
  function go(i) {
    if (i !== current && held()) return false;
    current = i;
    return true;
  }
  function step(d) { go((current + d + pages.length) % pages.length); }
  function held() { if (Status.draft) Status.show("Apply or discard the changes first"); return !!Status.draft; }
  onCurrentChanged: { focusRow = null; Status.row = null; }

  // ---- keyboard path inside a page ----
  property var focusRow: null
  onFocusRowChanged: Status.row = focusRow
  function moveFocus(d) {
    const rows = pageLoader.item?.focusRows?.() ?? [];
    if (!rows.length) return;
    const i = rows.indexOf(focusRow);
    const next = rows[i < 0 ? (d > 0 ? 0 : rows.length - 1) : (i + d + rows.length) % rows.length];
    if (focusRow) focusRow.focused = false;
    home.forceActiveFocus();          // out of a text box
    focusRow = next; next.focused = true;
    pageLoader.item.show(next);
  }
  function clearFocus() { if (focusRow) focusRow.focused = false; focusRow = null; }

  // ---- status line: every settings.json write gets a line and UNDO ----
  Connections {
    target: Settings
    function onWritten(key, before, after) {
      if (Status.suppress) return;
      // A drag writes many times: UNDO goes back to where it started.
      const first = Status.key === key && Status.undoFn ? Status.first : before;
      const row = Status.row;
      Qt.callLater(() => {
        const what = row?.label || key.split(".").pop();
        const v = row?.shown?.() ?? "";
        Status.show(what + (v ? " · " + v.toLowerCase() : "") + " · saved", () => Settings.set(key, first), key);
        Status.first = first;
      });
    }
  }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Item { id: home; focus: true }     // takes the keys when no text box has them
    Keys.onPressed: (e) => {
      if (Popup.current) {
        // An open dropdown takes the keys.
        if (!Popup.key(e.key) && (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab)) { Popup.close(); root.moveFocus(e.key === Qt.Key_Tab ? 1 : -1); }
        e.accepted = true;
      }
      // A display change waits for an answer: Enter keeps it, Esc takes it back.
      else if (Displays.pendingConfirm && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { Displays.keep(); e.accepted = true; }
      else if (Displays.pendingConfirm && e.key === Qt.Key_Escape) { Displays.revert(); e.accepted = true; }
      else if (Status.draft && e.key === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) { Status.draft.save(); e.accepted = true; }
      else if (e.key === Qt.Key_Escape) { if (root.focusRow) root.clearFocus(); else if (!root.held()) root.closeRequested(); e.accepted = true; }
      else if (e.key === Qt.Key_Tab) { root.moveFocus(1); e.accepted = true; }
      else if (e.key === Qt.Key_Backtab) { root.moveFocus(-1); e.accepted = true; }
      else if (root.focusRow && (e.key === Qt.Key_Left || e.key === Qt.Key_H)) { root.focusRow.kbStep(-1); e.accepted = true; }
      else if (root.focusRow && (e.key === Qt.Key_Right || e.key === Qt.Key_L)) { root.focusRow.kbStep(1); e.accepted = true; }
      else if (root.focusRow && (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { root.focusRow.kbActivate(); e.accepted = true; }
      else if (e.key === Qt.Key_Z && (e.modifiers & Qt.ControlModifier)) { Status.undo(); e.accepted = true; }
      else if (e.key === Qt.Key_Slash || (e.key === Qt.Key_F && (e.modifiers & Qt.ControlModifier))) { search.forceActiveFocus(); e.accepted = true; }
      else if (root.focusRow && (e.key === Qt.Key_Up || e.key === Qt.Key_Down)) { root.moveFocus(e.key === Qt.Key_Down ? 1 : -1); e.accepted = true; }
      else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) { root.step(-1); e.accepted = true; }
      else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) { root.step(1); e.accepted = true; }
      else if (e.key === Qt.Key_PageDown) { pageLoader.item?.scroll?.(1); e.accepted = true; }
      else if (e.key === Qt.Key_PageUp) { pageLoader.item?.scroll?.(-1); e.accepted = true; }
    }

    // ---- left column ----
    Item {
      id: side
      width: root.narrow ? 208 : 240; height: parent.height
      Row {
        x: 16; y: 18; spacing: 10
        Mark { anchors.verticalCenter: parent.verticalCenter }
        Label { text: "SETTINGS"; strong: true }
      }
      Box {
        x: 16; y: 48; width: parent.width - 32; height: Theme.controlM
        color: "transparent"
        line: search.activeFocus ? Theme.focusRing : Theme.hairline; stroke: search.activeFocus ? Theme.signal : Theme.ink
        Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "/"; tone: "muted" }
        TextInput {
          id: search
          x: 24; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody
          color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.paper
          clip: true
          onTextChanged: { root.query = text; results.currentIndex = 0; }
          Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Escape) { if (text) text = ""; else home.forceActiveFocus(); e.accepted = true; }
            else if (e.key === Qt.Key_Down) { results.step(1); e.accepted = true; }
            else if (e.key === Qt.Key_Up) { results.step(-1); e.accepted = true; }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
              const r = root.results[results.currentIndex]; if (r) root.open(r.page, r.anchor); e.accepted = true;
            }
          }
          Text {
            visible: !search.text
            text: "Search all settings"
            font: search.font; color: Theme.inkMuted
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }
      Rule { y: 92; width: parent.width }
      // Page list in groups: click or ▲ ▼ to switch. Hover only tints, so
      // moving the mouse across the list never changes the page.
      Flickable {
        id: list
        visible: root.query === ""
        y: 93; width: parent.width - 1; height: parent.height - y
        contentHeight: pageList.height + 16
        clip: true; boundsBehavior: Flickable.StopAtBounds
        function show(r) { contentY = Math.max(0, Math.min(contentHeight - height, Math.max(r.y + r.height + 8 - height, Math.min(contentY, r.y - 8)))); }
        Column {
        id: pageList
        width: parent.width
        Repeater {
          model: root.pages
          Column {
            id: item
            required property var modelData
            required property int index
            readonly property bool on: index === root.current
            onOnChanged: if (on) list.show(item)
            width: parent.width
            Item {
              visible: !!item.modelData.group
              width: parent.width; height: item.index === 0 ? 32 : 40
              Label { x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: item.modelData.group ? root.groupNo(item.index) + " " + item.modelData.group : ""; size: Theme.sizeCaption; tone: "muted" }
            }
            Rectangle {
              width: parent.width; height: Theme.controlM
              color: item.on ? Theme.ink : hover.containsMouse ? Theme.inkFaint : "transparent"
              Rectangle { visible: item.on; width: 3; height: parent.height; color: Theme.signal }
              Text {
                x: 16; height: parent.height; verticalAlignment: Text.AlignVCenter
                text: item.modelData.title
                font.family: Theme.sans; font.pixelSize: Theme.sizeBody
                color: item.on ? Theme.paper : Theme.ink; renderType: Text.NativeRendering
              }
              Rectangle {   // needs attention
                visible: !!root.attention[item.modelData.id]
                anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                width: 6; height: 6; color: Theme.signal
              }
              MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.go(item.index); home.forceActiveFocus(); } }
            }
          }
        }
        }
      }
      Text {
        visible: root.query !== "" && !root.results.length
        x: 16; y: 108; text: "No settings match"
        font.family: Theme.sans; font.pixelSize: Theme.sizeBody; color: Theme.inkMuted; renderType: Text.NativeRendering
      }
      ListView {
        id: results
        visible: root.query !== ""
        y: 93; width: parent.width - 1; height: parent.height - y
        clip: true; boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        model: root.results
        function step(d) { currentIndex = Math.max(0, Math.min(count - 1, currentIndex + d)); }
        delegate: Rectangle {
          id: hit
          required property var modelData
          required property int index
          readonly property bool on: ListView.isCurrentItem
          width: ListView.view.width; height: 48
          color: on ? Theme.ink : hitMouse.containsMouse ? Theme.inkFaint : "transparent"
          Column {
            x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
            Text { width: parent.width; elide: Text.ElideRight; text: hit.modelData.label; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; color: hit.on ? Theme.paper : Theme.ink; renderType: Text.NativeRendering }
            Text { width: parent.width; elide: Text.ElideRight; text: hit.modelData.right; font.family: Theme.sans; font.pixelSize: Theme.sizeHint; color: hit.on ? Theme.paper : Theme.inkMuted; opacity: hit.on ? 0.7 : 1; renderType: Text.NativeRendering }
          }
          MouseArea { id: hitMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open(hit.modelData.page, hit.modelData.anchor) }
        }
      }
      ScrollBar { view: results.visible ? results : list; anchors { right: parent.right; rightMargin: 4; top: parent.top; topMargin: 97; bottom: parent.bottom; bottomMargin: 4 } }
      Rule { anchors.right: parent.right; vertical: true; height: parent.height; end: true }
    }

    // ---- page ----
    Loader {
      id: pageLoader
      anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }
      readonly property var page: root.pages[root.current]
      anchors.bottomMargin: statusBar.height
      sourceComponent: ({ appearance, displays, brightness, sound, network, bluetooth, input, time, notifications, power, shortcuts, apps, startup, about })[page.id] ?? null
    }
    ScrollBar { visible: !!view && needed; view: pageLoader.item; anchors { right: parent.right; rightMargin: 4; top: parent.top; topMargin: 4; bottom: statusBar.top; bottomMargin: 4 } }
    Component { id: displays; DisplaysPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: brightness; BrightnessPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: sound; SoundPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: network; NetworkPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: bluetooth; BluetoothPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: input; InputPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: time; TimePage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: notifications; NotificationsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: power; PowerPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: shortcuts; ShortcutsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: apps; AppsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: startup; StartupPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }

    // Status line: the last change with UNDO, progress, and the keys.
    // Display changes take it over: they wait for KEEP and revert on their
    // own after 15 s. APPLY and KEEP are the filled (primary) buttons.
    Rectangle {
      id: statusBar
      anchors { left: side.right; right: parent.right; bottom: parent.bottom }
      height: 48
      color: Theme.paper
      Rule { width: parent.width }
      // Unsaved edits (Displays): APPLY, then the revert bar.
      Row {
        visible: !!Status.draft && !Displays.pendingConfirm
        x: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; color: Theme.signal }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, statusBar.width - 80 - 20 - draftButtons.width - 24)
          elide: Text.ElideRight
          text: Status.text || (Status.draft?.text ?? "")
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody
          color: Theme.ink; renderType: Text.NativeRendering
        }
      }
      Row {
        id: draftButtons
        visible: !!Status.draft && !Displays.pendingConfirm
        anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Button { text: "DISCARD"; onClicked: Status.draft?.discard() }
        Button { text: "APPLY"; primary: true; onClicked: Status.draft?.save() }
      }
      Row {
        visible: !Status.draft && !Displays.pendingConfirm
        x: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        // Named state (busy, connecting, done, error) as a StateCell; a
        // change with UNDO keeps the plain red square.
        Item {
          visible: !!Status.kind || !!Status.undoFn
          anchors.verticalCenter: parent.verticalCenter
          width: Status.kind ? 24 : 6; height: Status.kind ? 24 : 6
          StateCell { visible: !!Status.kind; anchors.centerIn: parent; width: 24; height: 24; kind: Status.kind || "idle" }
          Rectangle { visible: !Status.kind; anchors.fill: parent; color: Theme.signal }
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, statusBar.width - 80 - (legend.visible ? legend.width + 24 : 0) - (Status.kind ? 38 : 20) - (Status.undoFn ? undo.width + 14 : 0))
          maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
          text: Status.text
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody
          color: Theme.ink; renderType: Text.NativeRendering
        }
        Button { id: undo; visible: !!Status.undoFn; anchors.verticalCenter: parent.verticalCenter; text: "UNDO"; onClicked: Status.undo() }
      }
      KeyLegend {
        id: legend
        visible: !(root.narrow && Status.text) && !Status.draft && !Displays.pendingConfirm
        anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
        pairs: root.focusRow
          ? [["Change", ["◀", "▶"], (i) => root.focusRow?.kbStep(i ? 1 : -1)], ["Press", "Space", () => root.focusRow?.kbActivate()],
             ["Row", ["▲", "▼"], (i) => root.moveFocus(i ? 1 : -1)], ["Done", "Esc", () => root.clearFocus()]]
          : [["Page", ["▲", "▼"], (i) => root.step(i ? 1 : -1)],
             ["Rows", "Tab", () => root.moveFocus(1)], ["Find", "/", () => search.forceActiveFocus()], ["Close", "Esc", () => root.closeRequested()]]
      }
      Row {
        visible: Displays.pendingConfirm
        x: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; color: Theme.signal }
        Text {
          text: Displays.problem ? Displays.problem + ". Going back in " + Displays.countdown + " s." : "Does it look right? Going back in " + Displays.countdown + " s."
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody
          color: Theme.ink; renderType: Text.NativeRendering
        }
      }
      Row {
        visible: Displays.pendingConfirm
        anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Button { text: "REVERT"; key: "Esc"; onClicked: Displays.revert() }
        Button { text: "KEEP"; key: "↵"; primary: true; onClicked: Displays.keep() }
      }
    }
    Component { id: appearance; AppearancePage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: about; AboutPage { page: pageLoader.page; files: root.pages.filter((p) => p.writes) } }

    // Dropdown lists open here, over everything. A click or wheel outside
    // the list closes it.
    Item {
      id: overlay
      anchors.fill: parent
      z: 100
      Component.onCompleted: Popup.layer = overlay
      MouseArea {
        anchors.fill: parent
        visible: !!Popup.current
        onPressed: Popup.close()
        onWheel: Popup.close()
      }
    }
  }
}
