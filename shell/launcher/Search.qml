pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Launcher search. Pure functions plus a small launch-count store, so ranking
// learns what you open. Modes by prefix:
//   (none) apps    = calculator    > shell command
Singleton {
  id: root

  // Desktop entries load asynchronously after first use; bindings that read
  // `apps` re-run when the list arrives.
  readonly property var apps: DesktopEntries.applications.values.filter((e) => !e.noDisplay)

  // ---- launch counts: ~/.local/state/datum/launcher.json ----
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/datum"
  property var counts: ({})
  FileView {
    id: store
    path: root.stateDir + "/launcher.json"
    printErrors: false
    blockLoading: true
    onLoaded: { try { root.counts = JSON.parse(text()) || {}; } catch (e) { root.counts = {}; } }
  }
  function bump(id) {
    const c = Object.assign({}, counts);
    c[id] = (c[id] || 0) + 1;
    counts = c;
    Quickshell.execDetached(["mkdir", "-p", stateDir]);
    store.setText(JSON.stringify(c));
  }

  // ---- scoring ----
  // Higher is better; 0 means no match.
  function score(q, e) {
    const name = (e.name || "").toLowerCase();
    if (q === "") return 1;
    if (name === q) return 1000;
    if (name.startsWith(q)) return 800 - name.length;
    const words = name.split(/[\s\-_.]+/);
    if (words.some((w) => w.startsWith(q))) return 600 - name.length;
    // initials: "vsc" matches "Visual Studio Code"
    if (words.map((w) => w[0] || "").join("").startsWith(q)) return 500;
    if (name.includes(q)) return 400 - name.indexOf(q);
    const extra = [e.genericName, e.comment, (e.keywords || []).join(" "), e.id].join(" ").toLowerCase();
    if (extra.includes(q)) return 200;
    // subsequence: "ffx" matches "firefox"
    let i = 0;
    for (const ch of name) if (ch === q[i]) i++;
    return i === q.length ? 100 - name.length : 0;
  }

  function kindOf(e) {
    if (e.genericName) return e.genericName;
    const c = (e.categories || []).filter((x) => !x.startsWith("X-") && !["GTK", "Qt", "KDE", "GNOME", "Application"].includes(x));
    // "TerminalEmulator" -> "Terminal Emulator"
    return c.length ? c[c.length - 1].replace(/([a-z])([A-Z])/g, "$1 $2") : "App";
  }

  // Returns [{ kind: "app"|"calc"|"cmd", label, right, entry?, value? }]
  function query(text) {
    const t = text.trim();
    if (t.startsWith("=")) return calc(t.slice(1));
    if (t.startsWith(">")) {
      const cmd = t.slice(1).trim();
      return cmd === "" ? [{ kind: "hint", label: "Type a shell command", right: "" }]
                        : [{ kind: "cmd", label: cmd, right: "Run" }, { kind: "cmdterm", label: cmd, right: "Run in ghostty" }];
    }
    const q = t.toLowerCase();
    const apps = root.apps;
    const seen = new Set();
    return apps
      .map((e) => ({ e, s: score(q, e) }))
      .filter((x) => x.s > 0)
      .map((x) => ({ e: x.e, s: x.s + Math.min(counts[x.e.id] || 0, 50) * (q === "" ? 20 : 4) }))
      .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
      .filter((x) => { const k = x.e.name.toLowerCase(); if (seen.has(k)) return false; seen.add(k); return true; })
      .slice(0, 80)
      .map((x) => ({ kind: "app", label: x.e.name, right: kindOf(x.e), entry: x.e }));
  }

  function calc(expr) {
    const src = expr.trim();
    if (src === "") return [{ kind: "hint", label: "Type a sum, for example 12*4+2", right: "" }];
    if (!/^[\d\s+\-*/%().,^e]+$/i.test(src)) return [{ kind: "hint", label: "Only numbers and + - * / % ^ ( )", right: "" }];
    try {
      const v = Function('"use strict"; return (' + src.replace(/\^/g, "**").replace(/,/g, ".") + ")")();
      if (typeof v !== "number" || !isFinite(v)) throw 0;
      const out = Number.isInteger(v) ? String(v) : String(+v.toPrecision(12));
      return [{ kind: "calc", label: out, right: "Copy", value: out }];
    } catch (e) {
      return [{ kind: "hint", label: "…", right: "" }];
    }
  }

  function run(item) {
    if (!item) return false;
    switch (item.kind) {
    case "app": bump(item.entry.id); item.entry.execute(); return true;
    case "calc": Quickshell.execDetached(["wl-copy", item.value]); return true;
    case "cmd": Quickshell.execDetached(["sh", "-c", item.label]); return true;
    case "cmdterm": Quickshell.execDetached(["ghostty", "-e", "sh", "-c", item.label + "; exec $SHELL"]); return true;
    }
    return false;
  }
}
