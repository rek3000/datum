import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."

// Default apps through xdg-mime. mimeapps.list is shared with Plasma on
// purpose: a new default browser should hold in both sessions.
Page {
  id: root
  readonly property var kinds: [
    { label: "Web browser", mimes: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"] },
    { label: "File manager", mimes: ["inode/directory"] },
    { label: "Mail", mimes: ["x-scheme-handler/mailto"] },
    { label: "Text", mimes: ["text/plain"] },
    { label: "Images", mimes: ["image/png", "image/jpeg", "image/webp", "image/gif"] },
    { label: "Video", mimes: ["video/mp4", "video/x-matroska", "video/webm"] },
    { label: "Music", mimes: ["audio/mpeg", "audio/flac", "audio/ogg"] },
    { label: "PDF", mimes: ["application/pdf"] },
  ]
  property var apps: []          // [{ id, name, mimes: [] }]
  property var current: ({})     // mime -> desktop id
  // Every visible desktop entry with its MimeType list (user entries win).
  Process {
    running: true
    command: ["sh", "-c", `
      for d in "\${XDG_DATA_HOME:-$HOME/.local/share}" $(echo "\${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr ':' ' '); do
        [ -d "$d/applications" ] && find "$d/applications" -maxdepth 1 -name '*.desktop' 2>/dev/null
      done | while read -r f; do
        awk -v id="$(basename "$f")" -F= '
          /^\\[/ { main = ($0 == "[Desktop Entry]") }
          main && $1 == "Name" && !n { n = $2 }
          main && $1 == "MimeType" { m = $2 }
          main && ($1 == "NoDisplay" || $1 == "Hidden") && $2 == "true" { hide = 1 }
          END { if (m != "" && !hide) print id "|" n "|" m }' "$f"
      done`]
    stdout: StdioCollector {
      onStreamFinished: {
        const seen = {}, out = [];
        for (const l of text.trim().split("\n")) {
          const [id, name, m] = l.split("|"); if (!id || seen[id]) continue;
          seen[id] = true; out.push({ id, name, mimes: (m ?? "").split(";").filter((x) => x) });
        }
        root.apps = out.sort((a, b) => a.name.localeCompare(b.name));
      }
    }
  }
  Process {
    id: query
    running: true
    command: ["sh", "-c", "for m in " + root.kinds.map((k) => k.mimes[0]).join(" ") + "; do echo \"$m|$(xdg-mime query default $m)\"; done"]
    stdout: StdioCollector { onStreamFinished: { const c = {}; for (const l of text.trim().split("\n")) { const [m, id] = l.split("|"); c[m] = id; } root.current = c; } }
  }
  Process { id: setter; onExited: query.running = true }
  function setDefault(kind, id, quiet) {
    const was = current[kind.mimes[0]];
    if (!quiet) Status.show(kind.label + " · " + nameOf(id), was ? () => root.setDefault(kind, was, true) : null);
    setter.command = ["xdg-mime", "default", id].concat(kind.mimes);
    setter.running = true;
  }
  function nameOf(id) { return apps.find((a) => a.id === id)?.name ?? (id ? id.replace(/\.desktop$/, "") : "None"); }

  Section { name: "OPEN WITH"; note: "SHARED WITH PLASMA" }
  Repeater {
    model: root.kinds
    SettingRow {
      id: row
      required property var modelData
      readonly property var choices: root.apps.filter((a) => a.mimes.includes(modelData.mimes[0]))
      readonly property int at: choices.findIndex((a) => a.id === root.current[modelData.mimes[0]])
      label: modelData.label
      hint: choices.length + (choices.length === 1 ? " app can" : " apps can") + " open this."
      Stepper {
        textWidth: 260
        text: root.nameOf(root.current[row.modelData.mimes[0]])
        options: row.choices.map((a) => a.name)
        index: row.at
        onStep: (d) => {
          if (!row.choices.length) return;
          const i = ((row.at < 0 ? 0 : row.at + d) + row.choices.length) % row.choices.length;
          root.setDefault(row.modelData, row.choices[i].id);
        }
        onPicked: (i) => root.setDefault(row.modelData, row.choices[i].id)
      }
    }
  }
  SettingRow {
    label: "Terminal"
    hint: "Super+Q runs the first terminal found by hyprland.lua (ghostty first)."
    value: "Ghostty"
  }
}
