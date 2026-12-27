import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

Page {
  id: root
  // The desktop drawn small; it follows every setting on this page.
  aside: Component { Preview {} }
  function setMode(m) {
    const dir = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum";
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/mode"', "sh", dir, m]);
  }

  // Installed fonts, for the two font rows.
  property var fonts: []        // from fc-list: Qt also lists each weight as a family
  property var monos: []
  Process {
    running: true
    command: ["sh", "-c", "fc-list : family | sed 's/,.*//' | sort -fu; echo; fc-list :spacing=100 family | sed 's/,.*//' | sort -fu"]
    stdout: StdioCollector { onStreamFinished: { const [all, mono] = text.split("\n\n").map((t) => t.split("\n").filter((f) => f && !f.startsWith("."))); root.fonts = all; root.monos = mono ?? []; } }
  }
  // Settings.set also writes the key, so the value for DATUM's own fonts stays "geist" or "sometype".
  readonly property var faceNames: ["Geist", "Sometype Mono"].concat(fonts.filter((f) => f !== "Geist" && f !== "Sometype Mono"))
  readonly property var monoNames: ["Same family as text"].concat(monos)
  function faceKey(n) { return n === "Geist" ? "geist" : n === "Sometype Mono" ? "sometype" : n; }

  // The size is a Qt start value, so the shell and this window start again.
  function setSize(v) {
    if (v === Settings.value("look.sizePercent")) return;
    Settings.set("look.sizePercent", v);
    Quickshell.execDetached({ command: ["setsid", "-f", "sh", "-c", "sleep 0.4; pkill -f '^qs -c datum$'; pkill -f 'settings.qml$'; sleep 0.4; exec \"$1\" settings appearance", "sh", Quickshell.env("HOME") + "/.local/bin/datum"], environment: Run.clean });
  }

  Section { name: "TEXT" }
  SettingRow {
    label: "Interface size"
    hint: "For the shell and Settings. The shell restarts. To make apps larger too, use Displays, Scale."
    Choice {
      options: [90, 100, 110, 120, 135, 150].map((v) => ({ label: v + "%", value: v }))
      current: Settings.value("look.sizePercent"); onPicked: (v) => root.setSize(v)
    }
  }
  SettingRow {
    label: "Text font"
    hint: "Names, sentences and large figures."
    Dropdown {
      textWidth: 240
      text: Theme.sans; options: root.faceNames; index: root.faceNames.indexOf(Theme.sans)
      onPicked: (i) => Settings.set("look.face", root.faceKey(root.faceNames[i]))
      onStep: (d) => { const i = index + d; if (i >= 0 && i < options.length) picked(i); }
    }
  }
  SettingRow {
    label: "Label font"
    hint: "Labels, numbers and buttons. Fixed-width fonts only."
    Dropdown {
      textWidth: 240
      text: Settings.value("look.mono") || root.monoNames[0]; options: root.monoNames
      index: Math.max(0, root.monoNames.indexOf(Settings.value("look.mono")))
      onPicked: (i) => Settings.set("look.mono", i === 0 ? "" : root.monoNames[i])
      onStep: (d) => { const i = index + d; if (i >= 0 && i < options.length) picked(i); }
    }
  }

  Section { name: "STYLE" }
  SettingRow {
    label: "Light or dark"
    Choice { options: ["LIGHT", "DARK"]; current: Theme.themeName.toUpperCase(); onPicked: (v) => { const was = Theme.themeName; root.setMode(v.toLowerCase()); Status.show("Mode · " + v.toLowerCase(), () => root.setMode(was)); } }
  }
  SettingRow {
    label: "Apps follow the mode"
    hint: "Qt, KDE and libadwaita apps, browsers and Ghostty change with DATUM. Chrome needs a restart. Plasma keeps its own colors."
    Toggle { checked: Settings.value("look.appColors"); onToggled: (c) => Settings.set("look.appColors", c) }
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
