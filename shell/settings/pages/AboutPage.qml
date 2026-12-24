import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."

// Versions, GPUs, the shell's own memory and CPU, and doctor.sh results.
Page {
  id: root
  property var info: ({})
  property var files: []         // set by the window: pages and the file each writes
  property var doctor: ({ pass: 0, warn: 0, fail: 0, lines: [], ran: false })

  Process {
    running: true
    command: ["sh", "-c", `
      printf 'hypr=%s\\n' "$(hyprctl version -j 2>/dev/null | sed -n 's/.*"tag": *"\\([^"]*\\)".*/\\1/p' | head -1)"
      printf 'qs=%s\\n' "$(qs --version 2>/dev/null | head -1 | cut -d' ' -f2)"
      printf 'kernel=%s\\n' "$(uname -r)"
      printf 'session=%s\\n' "$XDG_CURRENT_DESKTOP"
      r=$(readlink -f "$(printf '%s' "$AQ_DRM_DEVICES" | cut -d: -f1)")
      [ -n "$r" ] && printf 'render=%s\\n' "$(basename "$(readlink -f /sys/class/drm/$(basename "$r")/device)")"
      lspci -Dmm 2>/dev/null | awk -F'"' '/VGA|Display|3D/ { sub(/ +$/, "", $1); print "gpu=" $1 "|" $6 }' | head -3
      p=$(pgrep -f '^qs -c datum$' | head -1)
      [ -n "$p" ] && printf 'rss=%s\\ncpu=%s\\nbackend=%s\\n' "$(ps -o rss= -p $p)" "$(ps -o pcpu= -p $p)" \
        "$(tr '\\0' '\\n' < /proc/$p/environ | sed -n 's/^QT_QUICK_BACKEND=//p')"
    `]
    stdout: StdioCollector {
      onStreamFinished: {
        const o = { gpus: [] };
        for (const l of text.split("\n")) {
          const i = l.indexOf("="); if (i < 0) continue;
          const k = l.slice(0, i), v = l.slice(i + 1).trim();
          if (k === "gpu") o.gpus.push(v); else o[k] = v;
        }
        root.info = o;
      }
    }
  }
  // The first device in AQ_DRM_DEVICES is the GPU Hyprland renders on.
  readonly property string renderPci: info.render ?? ""
  readonly property var gpuRows: (info.gpus ?? []).map((g) => {
    const [pci, name] = g.split("|");
    const short = (name.match(/\[(.*)\]/)?.[1] ?? name).split(" / ")[0];
    return short + " · " + pci.replace(/^0000:/, "") + (pci === renderPci ? " · renders" : "");
  })

  Process {
    id: doc
    running: true
    command: ["sh", "-c", 'd=$(readlink -f "$1"); "$d/../scripts/doctor.sh"', "sh", Quickshell.shellDir]
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.split("\n").map((l) => l.trim()).filter((l) => /^(PASS|WARN|FAIL)\s/.test(l));
        root.doctor = {
          ran: true,
          pass: lines.filter((l) => l.startsWith("PASS")).length,
          warn: lines.filter((l) => l.startsWith("WARN")).length,
          fail: lines.filter((l) => l.startsWith("FAIL")).length,
          lines: lines.filter((l) => !l.startsWith("PASS")),
        };
      }
    }
  }

  Section { name: "SYSTEM" }
  SettingRow { label: "Hyprland"; value: root.info.hypr ?? "…" }
  SettingRow { label: "Quickshell"; value: root.info.qs ?? "…" }
  SettingRow { label: "Kernel"; value: root.info.kernel ?? "…" }
  SettingRow { label: "Session"; value: (root.info.session ?? "…") + " · Ly · plain session" }
  SettingRow {
    label: "GPUs"
    hint: "Hyprland renders on the first device in AQ_DRM_DEVICES."
    value: root.gpuRows.join("\n") || "…"
  }

  Section { name: "SHELL"; note: "QS -C DATUM" }
  SettingRow { label: "Shell memory"; value: root.info.rss ? Math.round(parseInt(root.info.rss) / 1024) + " MB" : "…" }
  SettingRow { label: "Shell CPU"; hint: "Average since the shell started."; value: root.info.cpu ? root.info.cpu + " %" : "…" }
  SettingRow { label: "Renderer"; value: root.info.backend === "software" ? "Software (Qt Quick)" : root.info.rss ? "GPU" : "…" }

  Section {
    name: "COEXISTENCE CHECK"
    note: root.doctor.ran ? root.doctor.pass + " PASS · " + root.doctor.warn + " WARN · " + root.doctor.fail + " FAIL" : "RUNNING…"
  }
  SettingRow {
    label: "Coexistence check"
    hint: "scripts/doctor.sh: checks that Plasma and Hyprland do not break each other. Read-only."
    value: !root.doctor.ran ? "Running …" : root.doctor.fail ? "Failed" : "OK"
    Button { text: "RUN AGAIN"; onClicked: { root.doctor = Object.assign({}, root.doctor, { ran: false }); doc.running = true; } }
  }
  Repeater {
    model: root.doctor.lines
    SettingRow {
      required property string modelData
      label: modelData.slice(4).trim()
      mono: true
      value: modelData.slice(0, 4)
    }
  }

  Section { name: "WHERE SETTINGS LIVE" }
  Repeater {
    model: root.files
    SettingRow { required property var modelData; label: modelData.title; value: modelData.writes }
  }
}
