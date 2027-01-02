import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Dialogs
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

Page {
  id: root
  // The desktop drawn small; it follows every setting on this page.
  aside: Component { Preview {} }
  // `datum mode` writes the mode file and re-emits look.json/look.lua.
  function setMode(m) { Quickshell.execDetached(["datum", "mode", m]); }

  // Installed fonts, for the two font rows.
  property var fonts: []        // from fc-list: Qt also lists each weight as a family
  property var monos: []
  Process {
    running: true
    command: ["sh", "-c", "fc-list : family | sed 's/,.*//' | sort -fu; echo; fc-list :spacing=100 family | sed 's/,.*//' | sort -fu"]
    stdout: StdioCollector { onStreamFinished: { const [all, mono] = text.split("\n\n").map((t) => t.split("\n").filter((f) => f && !f.startsWith("."))); root.fonts = all; root.monos = mono ?? []; } }
  }
  // Settings.set also writes the key, so the value for DATUM's own fonts stays "geist" or "sometype".
  FileDialog {
    id: wallpaperDialog
    title: "Choose a wallpaper"
    nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp *.avif *.bmp *.gif)"]
    onAccepted: if (selectedFile) Settings.set("desktop.wallpaper", String(selectedFile).replace(/^file:\/\//, ""))
  }

  readonly property var faceNames: ["Geist", "Sometype Mono"].concat(fonts.filter((f) => f !== "Geist" && f !== "Sometype Mono"))
  readonly property var monoNames: ["Same family as text"].concat(monos)
  function faceKey(n) { return n === "Geist" ? "geist" : n === "Sometype Mono" ? "sometype" : n; }

  Section { name: "Text" }
  SettingRow {
    label: "Text font"
    hint: ""
    Dropdown {
      textWidth: 240
      text: Theme.sans; options: root.faceNames; index: root.faceNames.indexOf(Theme.sans)
      onPicked: (i) => Settings.set("look.face", root.faceKey(root.faceNames[i]))
      onStep: (d) => { const i = index + d; if (i >= 0 && i < options.length) picked(i); }
    }
  }
  SettingRow {
    label: "Key font"
    hint: ""
    Dropdown {
      textWidth: 240
      text: Settings.value("look.mono") || root.monoNames[0]; options: root.monoNames
      index: Math.max(0, root.monoNames.indexOf(Settings.value("look.mono")))
      onPicked: (i) => Settings.set("look.mono", i === 0 ? "" : root.monoNames[i])
      onStep: (d) => { const i = index + d; if (i >= 0 && i < options.length) picked(i); }
    }
  }

  Section { name: "Style" }
  SettingRow {
    label: "Light or dark"
    Choice { options: ["Light", "Dark"]; current: Theme.themeName === "dark" ? "Dark" : "Light"; onPicked: (v) => { const was = Theme.themeName; root.setMode(v.toLowerCase()); Status.show("Mode · " + v.toLowerCase(), () => root.setMode(was)); } }
  }
  SettingRow {
    label: "Apps follow the mode"
    hint: "Qt, KDE, GTK and browsers."
    Toggle { checked: Settings.value("look.appColors"); onToggled: (c) => Settings.set("look.appColors", c) }
  }
  SettingRow {
    label: "Bar"
    hint: ""
    Choice {
      options: [{ label: "Top", value: "top" }, { label: "Left", value: "left" }]
      current: Settings.barSide
      onPicked: (v) => Settings.set("bar.side", v)
    }
  }
  SettingRow {
    visible: !Theme.barStyle.left
    label: "Bar shape"
    hint: "Best with a wallpaper."
    Choice {
      options: [{ label: "Bar", value: "bar" }, { label: "Floating", value: "floating" }]
      current: Settings.barShape
      onPicked: (v) => Settings.set("bar.shape", v)
    }
  }

  SettingRow {
    label: "Reduce motion"
    hint: ""
    Toggle { checked: Settings.value("look.reduceMotion"); onToggled: (c) => Settings.set("look.reduceMotion", c) }
  }

  Section { name: "Desktop"; note: "Empty workspaces" }
  SettingRow {
    label: "Wallpaper"
    hint: ""
    value: Settings.wallpaperMode ? Settings.wallpaper.split("/").pop() : ""
    Row {
      spacing: 8
      Button { text: Settings.wallpaperMode ? "Change" : "Choose"; onClicked: wallpaperDialog.open() }
      Button { visible: Settings.wallpaperMode; text: "None"; onClicked: Settings.set("desktop.wallpaper", "") }
    }
  }
  SettingRow {
    visible: Settings.wallpaperMode
    label: "Shade"
    hint: ""
    Toggle { checked: Settings.scrim; onToggled: (c) => Settings.set("desktop.scrim", c) }
  }
  SettingRow {
    label: "Time"
    Toggle { checked: Settings.clockWidget; onToggled: (c) => Settings.set("desktop.clock", c) }
  }
  SettingRow {
    label: "System"
    hint: ""
    Toggle { checked: Settings.systemWidget; onToggled: (c) => Settings.set("desktop.system", c) }
  }
  SettingRow {
    label: "Daylight"
    hint: ""
    Toggle { checked: Settings.sunWidget; onToggled: (c) => Settings.set("desktop.sun", c) }
  }
  SettingRow {
    label: "Now playing"
    hint: "Hides private players."
    Toggle { checked: Settings.mediaWidget; onToggled: (c) => Settings.set("desktop.media", c) }
  }
}
