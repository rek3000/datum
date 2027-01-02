import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import "../../drawings"
import "../../drawings/art.js" as Art
import ".."

// Versions, GPUs, the shell's own memory and CPU, and the files Settings writes.
Page {
  id: root
  property var info: ({})
  property var files: []         // set by the window: pages and the file each writes
  // The shell's private memory against its budget (docs/performance.md:
  // shared Qt libraries do not count). The ruler runs to twice the budget,
  // so the budget sits at its middle tick.
  readonly property int budget: 100
  readonly property int mb: root.info.anon ? Math.round(parseInt(root.info.anon) / 1024) : -1
  stub: [["RSS", root.info.rss ? Math.round(parseInt(root.info.rss) / 1024) + " MB" : "…"], ["Renderer", root.info.backend === "software" ? "Software" : root.info.rss ? "GPU" : "…"], ["CPU", root.info.cpu ? root.info.cpu + " %" : "…"]]
  aside: Component { Dots { pitch: 4; rows: Art.scene("about") } }
  hero: mb >= 0 ? heroC : null
  Component {
    id: heroC
    Item {
      width: parent?.width ?? 0; height: frame.height
      Item {
        id: frame
        width: Math.min(parent.width, 560); height: col.height + 20
        Corners { anchors.fill: parent; anchors.margins: -6; pitch: 5; color: Theme.inkMuted }
        Column {
          id: col
          x: 14; y: 10
          width: parent.width - 28
          spacing: 6
          Figure { caption: "Shell private memory"; value: root.mb; unit: "MB / " + root.budget; channel: Theme.compute }
          Meter { width: Math.min(parent.width, 520); value: Math.min(100, root.mb / (root.budget * 2) * 100); tint: Theme.compute }
        }
      }
    }
  }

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
      [ -n "$p" ] && printf 'rss=%s\\nanon=%s\\ncpu=%s\\nbackend=%s\\n' "$(ps -o rss= -p $p)" "$(awk '/^RssAnon/ { print $2 }' /proc/$p/status)" "$(ps -o pcpu= -p $p)" \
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

  Section { name: "Updates" }
  SettingRow {
    label: "DATUM"
    hint: {
      const at = Updates.checked ? "Checked " + Qt.formatDateTime(new Date(Updates.checked * 1000), "d MMM, HH:mm") : "Not checked yet";
      const m = Updates.info.message ?? "";
      return Updates.updating ? m : Updates.available ? (m || "Version " + Updates.latest + " is available. The shell restarts, and your apps stay open.") : ["Version " + Updates.current, m || (Updates.checked ? "Up to date" : ""), at].filter((x) => x).join(" · ");
    }
    Row {
      spacing: 8
      Button {
        text: Updates.checking ? "Checking" : "Check"; interactive: !Updates.checking && !Updates.updating
        opacity: interactive ? 1 : 0.45
        onClicked: Updates.check()
      }
      Button {
        visible: Updates.available
        text: Updates.updating ? "Updating" : "Update"; primary: true; interactive: !Updates.updating
        opacity: interactive ? 1 : 0.45
        onClicked: Updates.update()
      }
    }
  }
  SettingRow {
    visible: Updates.available && (Updates.info.notes ?? "") !== ""
    label: "New in " + Updates.latest
    hint: Updates.info.notes ?? ""
    Button { text: "READ MORE ↗"; onClicked: Run.cmd(["xdg-open", "https://github.com/rek3000/datum/releases/tag/v" + Updates.latest]) }
  }
  SettingRow {
    label: "Look for new versions"
    hint: "Checks GitHub once a day."
    Toggle { checked: Settings.value("updates.check"); onToggled: (c) => Settings.set("updates.check", c) }
  }

  Section { name: "System" }
  SettingRow { label: "Hyprland"; value: root.info.hypr ?? "…" }
  SettingRow { label: "Quickshell"; value: root.info.qs ?? "…" }
  SettingRow { label: "Kernel"; value: root.info.kernel ?? "…" }
  SettingRow { label: "Session"; value: root.info.session ?? "…" }
  SettingRow {
    label: "GPUs"
    hint: root.renderPci ? "Hyprland draws on the GPU marked renders." : ""
    value: root.gpuRows.join("\n") || "…"
  }

  Section { name: "Files" }
  Repeater {
    model: root.files
    SettingRow { required property var modelData; label: modelData.title; value: modelData.writes }
  }
}
