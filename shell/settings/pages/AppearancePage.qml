import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

Page {
  id: root
  function setMode(m) {
    const dir = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/mode"', "sh", dir, m]);
  }

  Section { tag: "A"; name: "MODE"; note: "SHELL ONLY · APPS AND PLASMA UNCHANGED" }
  SettingRow {
    label: "Mode"
    hint: "Also: datum mode light|dark, or : dark in the launcher."
    value: Theme.themeName.toUpperCase()
    Choice { options: ["LIGHT", "DARK"]; current: Theme.themeName.toUpperCase(); onPicked: (v) => root.setMode(v.toLowerCase()) }
  }

  Section { tag: "B"; name: "DESKTOP"; note: "PRIMARY SCREEN · EMPTY WORKSPACES" }
  SettingRow {
    label: "Workspace numeral"
    hint: "The large outlined number of the current workspace."
    value: Settings.numeral ? "SHOWN" : "HIDDEN"
    Toggle { checked: Settings.numeral; onToggled: (c) => Settings.set("desktop.numeral", c) }
  }
  SettingRow {
    label: "Clock widget"
    value: Settings.clockWidget ? "SHOWN" : "HIDDEN"
    Toggle { checked: Settings.clockWidget; onToggled: (c) => Settings.set("desktop.clock", c) }
  }
  SettingRow {
    label: "System widget"
    hint: "CPU, memory, temperature, battery and uptime. Polls only while visible."
    value: Settings.systemWidget ? "SHOWN" : "HIDDEN"
    Toggle { checked: Settings.systemWidget; onToggled: (c) => Settings.set("desktop.system", c) }
  }
  SettingRow {
    label: "Now playing widget"
    hint: "Private and incognito players are never shown."
    value: Settings.mediaWidget ? "SHOWN" : "HIDDEN"
    Toggle { checked: Settings.mediaWidget; onToggled: (c) => Settings.set("desktop.media", c) }
  }
}
