import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

Page {
  id: root
  stub: [["MODE", Theme.themeName.toUpperCase()], ["FACE", Settings.value("look.face") === "sometype" ? "SOMETYPE" : "GEIST"]]
  function setMode(m) {
    const dir = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/mode"', "sh", dir, m]);
  }

  Section { name: "STYLE"; note: "SHELL ONLY" }
  SettingRow {
    label: "Mode"
    hint: "Also from the launcher: type : dark or : light."
    Choice { options: ["LIGHT", "DARK"]; current: Theme.themeName.toUpperCase(); onPicked: (v) => { const was = Theme.themeName; root.setMode(v.toLowerCase()); Status.show("Mode · " + v.toLowerCase(), () => root.setMode(was)); } }
  }
  SettingRow {
    label: "Display face"
    hint: "For the large numbers."
    say: Settings.value("look.face") === "sometype" ? "Sometype Mono" : "Geist"
    Choice {
      options: [{ label: "GEIST", value: "geist" }, { label: "SOMETYPE MONO", value: "sometype" }]
      current: Settings.value("look.face") === "sometype" ? "sometype" : "geist"
      onPicked: (v) => Settings.set("look.face", v)
    }
  }

  Section { name: "DESKTOP"; note: "EMPTY WORKSPACES" }
  SettingRow {
    label: "Workspace numeral"
    hint: "The large solid number of the current workspace."
    Toggle { checked: Settings.numeral; onToggled: (c) => Settings.set("desktop.numeral", c) }
  }
  SettingRow {
    label: "Time"
    Toggle { checked: Settings.clockWidget; onToggled: (c) => Settings.set("desktop.clock", c) }
  }
  SettingRow {
    label: "System line"
    hint: "CPU, memory, disk and temperature under the time."
    Toggle { checked: Settings.systemWidget; onToggled: (c) => Settings.set("desktop.system", c) }
  }
  SettingRow {
    label: "Sun line"
    hint: "Sunrise, sunset and daylight left, for your time zone's city."
    Toggle { checked: Settings.sunWidget; onToggled: (c) => Settings.set("desktop.sun", c) }
  }
  SettingRow {
    label: "Now playing"
    hint: "Private and incognito players are never shown."
    Toggle { checked: Settings.mediaWidget; onToggled: (c) => Settings.set("desktop.media", c) }
  }
}
