import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Apps started with the Hyprland session: DATUM's own list (settings.json
// startup.apps), never Plasma's autostart. Written to
// ~/.local/state/datum/hypr-startup.lua, which hypr/init.lua loads; it runs
// on the next login.
Page {
  id: root
  readonly property var list: Settings.value("startup.apps") ?? []
  function save(next) { Settings.set("startup.apps", next); }
  // Every write (UNDO too) rewrites the Lua file.
  Connections { target: Settings; function onWritten(key) { if (key === "startup.apps") root.write(Settings.value("startup.apps") ?? []); } }
  function write(next) {
    const L = ["-- Written by DATUM Settings > Startup. Runs once per Hyprland session.",
               'hl.on("hyprland.start", function ()'];
    for (const a of next) if (a.on) L.push("  hl.exec_cmd(" + JSON.stringify(a.cmd) + ")");
    L.push("end)");
    const path = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/hypr-startup.lua";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1"', "sh", path, L.join("\n")]);
  }

  Section { name: "ALWAYS STARTED"; note: "DATUM SHELL · FCITX5 · POLKIT · KWALLET" }
  SettingRow {
    label: "Session services"
    hint: "Started by hypr/autostart.lua. Plasma's autostart folder is never read here."
  }

  Section { name: "YOUR APPS"; note: root.list.length ? root.list.length + " APPS · NEXT LOGIN" : "NONE YET" }
  Repeater {
    model: root.list
    SettingRow {
      required property var modelData
      required property int index
      label: modelData.cmd
      mono: true
      Row {
        spacing: 6
        ConfirmButton { label: "REMOVE"; onConfirmed: root.save(root.list.filter((_, i) => i !== index)) }
        Toggle { checked: modelData.on; onToggled: (c) => root.save(root.list.map((a, i) => i === index ? Object.assign({}, a, { on: c }) : a)) }
      }
    }
  }
  SettingRow {
    label: "Add"
    hint: "A command, for example: discord --start-minimized."
    Row {
      spacing: 6
      Rectangle {
        width: 300; height: 30; color: "transparent"
        border.width: cmd.activeFocus ? Theme.focusRing : Theme.hairline; border.color: cmd.activeFocus ? Theme.signal : Theme.ink
        TextInput {
          id: cmd
          anchors.fill: parent; anchors.margins: 7
          font.family: Theme.mono; font.pixelSize: Theme.sizeBody; color: Theme.ink
          onAccepted: add.clicked(null)
        }
      }
      Button { id: add; text: "ADD"; onClicked: { const c = cmd.text.trim(); if (c) { root.save(root.list.concat([{ cmd: c, on: true }])); cmd.text = ""; } } }
    }
  }
}
