import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "../primitives"
import "../services"

// Help page of the session menu: the keys to know, read from Hyprland when the
// page opens, so a key changed in Settings > Shortcuts or in hyprland.lua shows
// as it is now. A bind that does not exist has no row.
Column {
  id: root
  signal done()                       // a link was opened: close the menu
  property var binds: []
  readonly property var links: [
    { key: "K", label: "ALL SHORTCUTS", cmd: [Quickshell.env("HOME") + "/.local/bin/datum", "settings", "shortcuts"] },
    { key: "T", label: "TOUR", run: () => { Ui.tourOpen = true; } },
    { key: "D", label: "ONLINE DOCS", cmd: ["xdg-open", "https://github.com/rek3000/datum#readme"] },
    { key: "R", label: "REPORT A PROBLEM", cmd: ["xdg-open", "https://github.com/rek3000/datum/issues"] },
  ]
  function open(link) {
    done();                           // first: the tour needs the keyboard
    if (link.run) link.run(); else Quickshell.execDetached(link.cmd);
  }
  // Returns false for a key that is not a link.
  function press(letter) { const l = links.find((x) => x.key === letter); if (l) open(l); return !!l; }

  // [label, how to find the bind]: DATUM binds by description, the ones in the
  // user's hyprland.lua by what they do.
  readonly property var groups: [
    { name: "Open", rows: [["Launcher", "DATUM launcher"], ["Find files", "Launcher: search files"], ["Quick settings", "Launcher: settings and actions"],
      ["Clipboard history", "Clipboard history"], ["Settings", "DATUM Settings"], ["This menu", "DATUM session menu"], ["Lock", "Lock the screen"], ["Next power profile", "Next power profile"]] },
    { name: "Windows", rows: [["Close", "(close)"], ["Fullscreen", "Fullscreen the active window"], ["Float or tile", "(float)"], ["Go to the next", "Next window on this workspace"], ["Go that way", "Focus the window on the left", "arrows"], ["Move that way", "Move the window left", "arrows"], ["Floating or tiled", "Switch between floating and tiled windows"], ["Drag", "(drag)"], ["Resize", "(resize)"]] },
    { name: "Workspaces", rows: [["Overview", "Overview"], ["Previous", "Previous workspace on this monitor"], ["Go to", "Workspace 1 on this monitor", true], ["Send window to", "Send window to workspace 1 on this monitor", true]] },
    { name: "Screenshot", rows: [["Choose", "Screenshot: choose region, window or screen"], ["Region", "Screenshot of a region"], ["Window", "Screenshot of the active window"], ["This screen", "Screenshot of the current monitor"], ["All screens", "Screenshot of all monitors"]] },
  ]
  readonly property var names: ({ "mouse:272": "Left drag", "mouse:273": "Right drag", slash: "/", comma: ",", semicolon: ";", Escape: "Esc" })
  function keysOf(b, range) {
    const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(([m]) => b.modmask & m).map(([, n]) => n);
    return mods.concat([range === "arrows" && b.key.toLowerCase() === "left" ? "arrows" : (names[b.key] ?? b.key) + (range && b.key === "1" ? " to 9" : "")]);
  }
  function rowsOf(g) {
    return g.rows.map(([label, want, range]) => {
      const b = binds.find((x) => want.startsWith("(") ? !x.description && (x.dispatcher ?? "").includes(want) : x.description === want);
      return b ? { label, caps: keysOf(b, range) } : null;
    }).filter((r) => r);
  }
  Process {
    running: true
    command: ["hyprctl", "-j", "binds"]
    stdout: StdioCollector { onStreamFinished: { try { root.binds = JSON.parse(text); } catch (e) { console.warn("datum: help:", e); } } }
  }

  component Group: Column {
    id: group
    property var info
    readonly property var rows: root.rowsOf(info)
    visible: rows.length > 0
    width: parent.width
    Label { height: 24; text: group.info.name; strong: true }
    Rule { width: parent.width }
    Repeater {
      model: group.rows
      Item {
        required property var modelData
        width: group.width; height: 28
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.label
          font.family: Theme.sans; font.pixelSize: Theme.sizeBody
          color: Theme.ink; renderType: Text.NativeRendering
        }
        Row {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          spacing: 3
          Repeater { model: modelData.caps; KeyCap { required property string modelData; text: modelData } }
        }
        Rule { anchors.bottom: parent.bottom; width: parent.width; faint: true }
      }
    }
  }

  topPadding: 10; bottomPadding: 18
  spacing: 18
  Row {
    x: Theme.gapM; spacing: 28
    readonly property int half: (root.width - 2 * Theme.gapM - spacing) / 2
    Column { width: parent.half; spacing: 16; Group { info: root.groups[0] } Group { info: root.groups[2] } }
    Column { width: parent.half; spacing: 16; Group { info: root.groups[1] } Group { info: root.groups[3] } }
  }
  Text {
    x: Theme.gapM; width: root.width - 2 * Theme.gapM; wrapMode: Text.Wrap
    color: Theme.inkMuted; font.family: Theme.sans; font.pixelSize: Theme.sizeHint; renderType: Text.NativeRendering
    text: "Click the clock, volume or battery in the bar to open its panel. ? shows the panel's keys."
  }
  Row {
    x: Theme.gapM; spacing: 8
    Repeater {
      model: root.links
      Button { required property var modelData; key: modelData.key; text: modelData.label; onClicked: root.open(modelData) }
    }
  }
}
