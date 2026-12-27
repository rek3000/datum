import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

Page {
  id: root
  // The desktop drawn small; it follows every setting on this page.
  hero: Component { Preview {} }
  stub: [["MODE", Theme.themeName.toUpperCase()], ["FACE", Settings.value("look.face") === "sometype" ? "SOMETYPE" : "GEIST"]]
  function setMode(m) {
    const dir = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/mode"', "sh", dir, m]);
  }

  Section { name: "STYLE" }
  SettingRow {
    label: "Mode"
    Choice { options: ["LIGHT", "DARK"]; current: Theme.themeName.toUpperCase(); onPicked: (v) => { const was = Theme.themeName; root.setMode(v.toLowerCase()); Status.show("Mode · " + v.toLowerCase(), () => root.setMode(was)); } }
  }
  SettingRow {
    label: "Apps follow the mode"
    hint: "Qt, KDE and libadwaita apps, browsers and Ghostty change with DATUM. Chrome needs a restart. Plasma keeps its own colors."
    Toggle { checked: Settings.value("look.appColors"); onToggled: (c) => Settings.set("look.appColors", c) }
  }
  SettingRow {
    label: "Typeface"
    hint: "All text in the shell and Settings."
    say: Settings.value("look.face") === "sometype" ? "Sometype Mono" : "Geist"
    Choice {
      options: [{ label: "GEIST", value: "geist" }, { label: "SOMETYPE MONO", value: "sometype" }]
      current: Settings.value("look.face") === "sometype" ? "sometype" : "geist"
      onPicked: (v) => Settings.set("look.face", v)
    }
  }
  SettingRow {
    label: "Bar"
    hint: "A strip along the top, or a column on the left with big workspace blocks."
    Choice {
      options: [{ label: "TOP", value: "top" }, { label: "LEFT", value: "left" }]
      current: Theme.barSide
      onPicked: (v) => Settings.set("bar.side", v)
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
    label: "System"
    hint: "CPU, memory, disk and temperature under the time."
    Toggle { checked: Settings.systemWidget; onToggled: (c) => Settings.set("desktop.system", c) }
  }
  SettingRow {
    label: "Sun path"
    hint: "The sun's path from sunrise to sunset, at the place in Time and place."
    Toggle { checked: Settings.sunWidget; onToggled: (c) => Settings.set("desktop.sun", c) }
  }
  SettingRow {
    label: "Grid"
    hint: "Faint crosses on the desktop every 96 px."
    Toggle { checked: Settings.value("desktop.grid"); onToggled: (c) => Settings.set("desktop.grid", c) }
  }
  SettingRow {
    label: "Now playing"
    hint: "Private and incognito players are never shown."
    Toggle { checked: Settings.mediaWidget; onToggled: (c) => Settings.set("desktop.media", c) }
  }
}
