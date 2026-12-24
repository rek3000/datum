import QtQuick
import Quickshell
import "../theme"
import "../primitives"
import "../services"
import "pages"

// DATUM Settings window: page list and search on the left, the page on the
// right. Pages that are not built yet say which phase brings them and offer
// the shell panel that covers them today.
FloatingWindow {
  id: root
  title: "DATUM Settings"
  color: Theme.paper
  implicitWidth: 1440
  implicitHeight: 900
  minimumSize: Qt.size(960, 600)

  property int current: 0
  signal closeRequested()

  // id, title, summary, file it writes, search keywords, phase, shell panel.
  readonly property var pages: [
    { id: "appearance", title: "Appearance", summary: "Light or dark, and what the desktop shows.", writes: "~/.CONFIG/DATUM/SETTINGS.JSON", keys: "theme mode light dark numeral widgets clock media system desktop look" },
    { id: "displays", title: "Displays", summary: "Arrange screens, pick modes and scale. Changes apply at once and revert after 15 s unless kept.", writes: "~/.LOCAL/STATE/DATUM/MONITORS.LUA", keys: "monitor screen resolution refresh scale rotation mirror primary vrr layout" },
    { id: "brightness", title: "Brightness and night", summary: "Brightness of each screen and the night filter schedule.", writes: "~/.LOCAL/STATE/DATUM/NIGHT.JSON", keys: "backlight ddc dim night light warm temperature schedule" },
    { id: "sound", title: "Sound", summary: "Output and input devices, their volume, and each app that plays.", writes: "PIPEWIRE (LIVE)", keys: "audio volume speaker microphone output input pipewire" },
    { id: "network", title: "Network", summary: "Wi-Fi, wired and tunnel devices, and VPNs.", writes: "NETWORKMANAGER", keys: "wifi wireless ethernet vpn password" },
    { id: "bluetooth", title: "Bluetooth", summary: "Pair, connect and forget devices.", writes: "BLUEZ", keys: "bluetooth pair headphones" },
    { id: "input", title: "Input", summary: "Pointer speed per device, touchpad and keyboard. Mouse settings are for this session; Plasma keeps its own.", writes: "~/.LOCAL/STATE/DATUM/HYPR-INPUT.LUA", keys: "mouse touchpad pointer speed acceleration tap scroll keyboard repeat layout fcitx" },
    { id: "notifications", title: "Notifications", summary: "Do not disturb, its automatic rules and schedule, history, and popups per app.", writes: "~/.CONFIG/DATUM/SETTINGS.JSON", keys: "dnd do not disturb popups history quiet" },
    { id: "power", title: "Power", summary: "Idle timers, battery warnings, power profile and the lid.", writes: "~/.CONFIG/DATUM/SETTINGS.JSON", keys: "idle lock suspend dim battery lid profile sleep" },
    { id: "shortcuts", title: "Shortcuts", summary: "Every key bind, with a filter and a conflict check. DATUM binds live in hypr/binds.lua.", keys: "keys binds keyboard shortcuts hotkeys" },
    { id: "apps", title: "Default apps", summary: "Browser, file manager, mail and viewers.", writes: "MIMEAPPS.LIST (SHARED WITH PLASMA)", keys: "browser terminal mime default open with" },
    { id: "startup", title: "Startup", summary: "Apps started with the Hyprland session. Plasma autostart is never used.", writes: "~/.LOCAL/STATE/DATUM/HYPR-STARTUP.LUA", keys: "autostart login startup" },
    { id: "about", title: "About", summary: "Versions, GPU, shell resources and the coexistence check.", keys: "version hyprland quickshell kernel gpu memory doctor about" },
  ]

  // Search index: pages plus individual rows (label jumps to that row).
  readonly property var index: [
    { page: "appearance", label: "Mode", keys: "light dark theme" },
    { page: "appearance", label: "Workspace numeral", keys: "desktop number background" },
    { page: "appearance", label: "Clock widget", keys: "desktop time" },
    { page: "appearance", label: "System widget", keys: "desktop cpu memory battery" },
    { page: "appearance", label: "Now playing widget", keys: "desktop media music" },
    { page: "displays", label: "Mode", keys: "resolution refresh rate hz" },
    { page: "displays", label: "Scale", keys: "zoom size hidpi" },
    { page: "displays", label: "Rotation", keys: "rotate portrait transform" },
    { page: "displays", label: "Variable refresh", keys: "vrr freesync adaptive sync" },
    { page: "displays", label: "Primary", keys: "main screen widgets tray" },
    { page: "displays", label: "Mirror", keys: "duplicate clone projector" },
    { page: "brightness", label: "Night filter", keys: "night light warm blue" },
    { page: "brightness", label: "Schedule", keys: "night time sunset" },
    { page: "brightness", label: "Warmth", keys: "night temperature kelvin" },
    { page: "sound", label: "Volume", keys: "loud speaker output" },
    { page: "network", label: "Wi-Fi", keys: "wireless radio join password" },
    { page: "bluetooth", label: "Scan for devices", keys: "pair discover headphones" },
    { page: "notifications", label: "Do not disturb", keys: "dnd quiet focus" },
    { page: "notifications", label: "On a schedule", keys: "dnd night time" },
    { page: "notifications", label: "History size", keys: "notifications kept" },
    { page: "input", label: "Tap to click", keys: "touchpad" },
    { page: "input", label: "Natural scroll", keys: "touchpad reverse" },
    { page: "input", label: "Repeat delay", keys: "keyboard key" },
    { page: "power", label: "Lock", keys: "idle timeout screen" },
    { page: "power", label: "Suspend", keys: "sleep idle" },
    { page: "power", label: "Power profile", keys: "performance balanced power saver" },
    { page: "power", label: "Low warning", keys: "battery" },
    { page: "apps", label: "Web browser", keys: "default browser http" },
    { page: "apps", label: "File manager", keys: "default folder directory" },
    { page: "about", label: "Hyprland", keys: "version" },
    { page: "about", label: "GPUs", keys: "graphics card amd" },
    { page: "about", label: "Shell memory", keys: "ram rss" },
    { page: "about", label: "Coexistence check", keys: "doctor plasma kde" },
  ]

  property string query: ""
  readonly property var results: {
    const q = query.trim().toLowerCase();
    if (!q) return [];
    const words = q.split(/\s+/);
    const hit = (s) => words.every((w) => s.toLowerCase().includes(w));
    const out = [];
    for (const p of pages) if (hit(p.title + " " + p.keys)) out.push({ page: p.id, label: p.title, right: "PAGE" });
    for (const r of index) if (hit(r.label + " " + r.keys)) out.push({ page: r.page, label: r.label, right: pageOf(r.page).title, anchor: r.label });
    return out;
  }
  function pageOf(id) { return pages.find((p) => p.id === id) ?? pages[0]; }
  function open(id, anchor) {
    const i = pages.findIndex((p) => p.id === id);
    if (i >= 0) current = i;
    query = ""; search.text = "";
    if (anchor) Qt.callLater(() => pageLoader.item?.reveal?.(anchor));
    keys.forceActiveFocus();
  }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: (e) => {
      if (e.key === Qt.Key_Escape) { root.closeRequested(); e.accepted = true; }
      else if (e.key === Qt.Key_Slash || (e.key === Qt.Key_F && (e.modifiers & Qt.ControlModifier))) { search.forceActiveFocus(); e.accepted = true; }
      else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) { root.current = (root.current + root.pages.length - 1) % root.pages.length; e.accepted = true; }
      else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) { root.current = (root.current + 1) % root.pages.length; e.accepted = true; }
      else if (e.key === Qt.Key_PageDown) { pageLoader.item?.scroll?.(1); e.accepted = true; }
      else if (e.key === Qt.Key_PageUp) { pageLoader.item?.scroll?.(-1); e.accepted = true; }
    }

    // ---- left column ----
    Item {
      id: side
      width: 270; height: parent.height
      Row {
        x: 16; y: 18; spacing: 10
        Mark { anchors.verticalCenter: parent.verticalCenter }
        Label { text: "SETTINGS"; strong: true }
      }
      Rectangle {
        x: 16; y: 48; width: parent.width - 32; height: 28
        color: "transparent"
        border.width: search.activeFocus ? 2 : Theme.hairline; border.color: Theme.ink
        Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "/"; tone: "muted" }
        TextInput {
          id: search
          x: 24; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
          font.family: Theme.sans; font.pixelSize: 12
          color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.paper
          clip: true
          onTextChanged: { root.query = text; results.currentIndex = 0; }
          Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Escape) { if (text) text = ""; else keys.forceActiveFocus(); e.accepted = true; }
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
      // Page list: click or ▲ ▼ to switch. Hover only tints, so moving the
      // mouse across the list never changes the page.
      Column {
        visible: root.query === ""
        y: 100; width: parent.width - 1
        Repeater {
          model: root.pages
          Rectangle {
            id: item
            required property var modelData
            required property int index
            readonly property bool on: index === root.current
            width: parent.width; height: Theme.sizeLabel + 13
            color: on ? Theme.ink : hover.containsMouse ? Theme.inkFaint : "transparent"
            Label { width: 20; height: parent.height; horizontalAlignment: Text.AlignHCenter; text: item.on ? "▶" : ""; tone: "paper"; size: Theme.sizeLabel - 2 }
            Label { x: 20; height: parent.height; text: String(item.index + 1).padStart(2, "0"); tone: item.on ? "paper" : "muted"; opacity: item.on ? 0.6 : 1 }
            Label { x: 46; height: parent.height; text: item.modelData.title; tone: item.on ? "paper" : "ink" }
            Label { anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height; text: item.modelData.phase ?? ""; size: Theme.sizeCaption; tone: item.on ? "paper" : "faint" }
            MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: { root.current = item.index; keys.forceActiveFocus(); } }
          }
        }
      }
      MenuList {
        id: results
        visible: root.query !== ""
        y: 100; width: parent.width - 1
        model: root.results.length ? root.results : [{ label: "No settings match", right: "" }]
        onActivated: (i) => { const r = root.results[i]; if (r) root.open(r.page, r.anchor); }
      }
      Rule { anchors.bottom: legend.top; anchors.bottomMargin: 10; width: parent.width; faint: true }
      KeyLegend {
        id: legend
        x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        spacing: 16
        pairs: [["PAGE", "▲ ▼"], ["FIND", "/"], ["CLOSE", "ESC"]]
      }
      Rectangle { anchors.right: parent.right; width: Theme.hairline; height: parent.height; color: Theme.ink }
    }

    // ---- page ----
    Loader {
      id: pageLoader
      anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }
      readonly property var page: root.pages[root.current]
      anchors.bottomMargin: revertBar.visible ? revertBar.height : 0
      sourceComponent: ({ appearance, displays, brightness, sound, network, bluetooth, input, notifications, power, shortcuts, apps, startup, about })[page.id] ?? pending
    }
    Component { id: displays; DisplaysPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: brightness; BrightnessPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: sound; SoundPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: network; NetworkPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: bluetooth; BluetoothPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: input; InputPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: notifications; NotificationsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: power; PowerPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: shortcuts; ShortcutsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: apps; AppsPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: startup; StartupPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }

    // Display changes wait here for KEEP; they revert on their own after 15 s.
    // KEEP is this window's one red element.
    Rectangle {
      id: revertBar
      visible: Displays.pendingConfirm
      anchors { left: side.right; right: parent.right; bottom: parent.bottom }
      height: 52
      color: Theme.paper
      Rule { width: parent.width }
      Row {
        anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Label { anchors.verticalCenter: parent.verticalCenter; text: Displays.lastChange + " · applied" }
        Label { anchors.verticalCenter: parent.verticalCenter; text: "REVERTS IN"; tone: "muted" }
        Label { anchors.verticalCenter: parent.verticalCenter; width: 32; text: Displays.countdown + " S"; strong: true }
        Button { text: "REVERT"; onClicked: Displays.revert() }
        Button { text: "KEEP"; accent: true; onClicked: Displays.keep() }
      }
    }
    Component { id: appearance; AppearancePage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: about; AboutPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
    Component { id: pending; PendingPage { number: root.current + 1; total: root.pages.length; page: pageLoader.page } }
  }
}
