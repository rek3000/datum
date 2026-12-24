import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."

// Every key bind Hyprland has, with a filter and a conflict check.
// DATUM's own binds live in hypr/binds.lua; others come from hyprland.lua.
Page {
  id: root
  property var binds: []
  property string filter: ""
  readonly property var modNames: [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]]
  function combo(b) { return modNames.filter(([m]) => b.modmask & m).map(([, n]) => n).concat([b.key.toUpperCase()]).join(" + "); }
  Process {
    running: true
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.binds = JSON.parse(text).filter((b) => b.key || b.keycode)
            .map((b) => ({ combo: root.combo(b), mouse: !!b.mouse, datum: !!b.description,
                           // Lua binds hide their arguments; DATUM's binds carry a description.
                           action: b.description || (b.dispatcher ?? "").replace(/^HL\.Dispatcher\((.*)\)$/, "$1").replace(/_/g, " ") + " · hyprland.lua" }));
        } catch (e) {}
      }
    }
  }
  readonly property var counts: { const c = {}; for (const b of binds) c[b.combo] = (c[b.combo] ?? 0) + 1; return c; }
  readonly property var conflicts: Object.keys(counts).filter((k) => counts[k] > 1)
  readonly property var shown: {
    const w = filter.toLowerCase().split(/\s+/).filter((x) => x);
    return binds.filter((b) => w.every((x) => (b.combo + " " + b.action).toLowerCase().includes(x)))
                .sort((a, b) => a.combo.localeCompare(b.combo));
  }

  Section { name: "FIND"; note: root.binds.length + " BINDS · " + (root.conflicts.length ? root.conflicts.length + " CONFLICTS" : "NO CONFLICTS") }
  SettingRow {
    label: "Filter"
    hint: "Matches keys and actions, for example: super print."
    Rectangle {
      width: 300; height: 30; color: "transparent"
      border.width: input.activeFocus ? Theme.focusRing : Theme.hairline; border.color: input.activeFocus ? Theme.signal : Theme.ink
      TextInput {
        id: input
        anchors.fill: parent; anchors.margins: 7
        font.family: Theme.mono; font.pixelSize: Theme.sizeBody; color: Theme.ink
        onTextChanged: root.filter = text
        Keys.onEscapePressed: text = ""
      }
    }
  }
  SettingRow {
    visible: root.conflicts.length > 0
    label: "Conflicts"
    hint: "The same keys bound more than once. Hyprland runs every match."
    value: root.conflicts.join("\n")
  }

  Section { name: "BINDS"; note: root.shown.length + " SHOWN" }
  Repeater {
    model: root.shown
    SettingRow {
      required property var modelData
      label: modelData.combo
      mono: true
      hint: modelData.action
      value: root.counts[modelData.combo] > 1 ? "Conflict" : modelData.datum ? "DATUM" : modelData.mouse ? "Mouse" : ""
    }
  }
}
