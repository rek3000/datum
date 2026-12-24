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

  Section { name: "MODE"; note: "SHELL ONLY · APPS AND PLASMA UNCHANGED" }
  SettingRow {
    label: "Mode"
    hint: "Also from the launcher: type : dark or : light."
    Choice { options: ["LIGHT", "DARK"]; current: Theme.themeName.toUpperCase(); onPicked: (v) => { const was = Theme.themeName; root.setMode(v.toLowerCase()); Status.show("Mode · " + v.toLowerCase(), () => root.setMode(was)); } }
  }
  SettingRow {
    label: "Display face"
    hint: "Typeface for the large numbers: clock, workspace numeral, readouts."
    say: Settings.value("look.face") === "sometype" ? "Sometype Mono" : "Geist"
    Choice {
      options: [{ label: "GEIST", value: "geist" }, { label: "SOMETYPE MONO", value: "sometype" }]
      current: Settings.value("look.face") === "sometype" ? "sometype" : "geist"
      onPicked: (v) => Settings.set("look.face", v)
    }
  }

  Section { name: "DESKTOP"; note: "PRIMARY SCREEN · EMPTY WORKSPACES" }
  SettingRow {
    label: "Workspace numeral"
    hint: "The large solid number of the current workspace."
    Toggle { checked: Settings.numeral; onToggled: (c) => Settings.set("desktop.numeral", c) }
  }
  SettingRow {
    label: "Clock widget"
    Toggle { checked: Settings.clockWidget; onToggled: (c) => Settings.set("desktop.clock", c) }
  }
  SettingRow {
    label: "System widget"
    hint: "CPU, memory, temperature, battery and uptime. Polls only while visible."
    Toggle { checked: Settings.systemWidget; onToggled: (c) => Settings.set("desktop.system", c) }
  }
  SettingRow {
    label: "Now playing widget"
    hint: "Private and incognito players are never shown."
    Toggle { checked: Settings.mediaWidget; onToggled: (c) => Settings.set("desktop.media", c) }
  }
}
