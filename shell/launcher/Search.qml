pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../services"
import "../theme"

// Launcher search. Pure functions plus a small launch-count store, so ranking
// learns what you open. Modes by prefix:
//   (none) apps   = calculator   > shell command   / files   : settings
//   # clipboard history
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

  // ---- files (/): fd over $HOME, hidden and git-ignored files skipped ----
  readonly property string home: Quickshell.env("HOME")
  property string fileQuery: ""          // what the user typed after "/"
  property string fileRanFor: ""         // query of the results in fileHits
  property var fileHits: []
  property bool fileBusy: false
  function requestFiles(q) {
    q = q.trim();
    if (q === fileQuery && fileRanFor === q) return;
    fileQuery = q;
    if (q.length < 2) { fileHits = []; fileRanFor = q; fileTimer.stop(); return; }
    fileTimer.restart();
  }
  Timer {
    id: fileTimer
    interval: 120        // wait for a pause in typing
    // One fd at a time. A query typed while fd runs starts when it exits
    // (killing and restarting a Process in one tick does not restart it).
    onTriggered: {
      if (fdProc.running) return;
      const q = root.fileQuery;
      if (q.length < 2) return;
      // "proj desk" matches ".../Projects/.../desktop": words in order, any gap.
      const re = q.split(/\s+/).map((w) => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*");
      fdProc.ranFor = q;
      fdProc.command = ["fd", "--color=never", "--absolute-path", "--ignore-case", "--max-results", "400",
                        "--exclude", "node_modules", "--exclude", ".cache", "--exclude", "go/pkg",
                        "--full-path", re, root.home];
      root.fileBusy = true;
      fdProc.running = true;
    }
  }
  Process {
    id: fdProc
    property string ranFor: ""
    onExited: if (ranFor !== root.fileQuery) fileTimer.restart()
    stdout: StdioCollector {
      onStreamFinished: {
        if (fdProc.ranFor !== root.fileQuery) return;   // a newer query is running
        root.fileBusy = false;
        root.fileRanFor = fdProc.ranFor;
        root.fileHits = root.rankFiles(fdProc.ranFor, text.split("\n").filter((l) => l !== ""));
      }
    }
  }
  function rankFiles(q, paths) {
    const last = q.toLowerCase().split(/\s+/).pop();
    return paths.map((p) => {
      const dir = p.endsWith("/");
      const clean = dir ? p.slice(0, -1) : p;
      const cut = clean.lastIndexOf("/");
      const name = clean.slice(cut + 1), parent = clean.slice(0, cut);
      const n = name.toLowerCase();
      let s = n === last ? 1000 : n.startsWith(last) ? 800 : n.includes(last) ? 600 - n.indexOf(last) : 300;
      s -= (clean.split("/").length - 3) * 6;          // shallower first
      return { s, item: { kind: "file", label: name + (dir ? "/" : ""), right: parent.replace(root.home, "~") || "/", value: clean, dir } };
    }).sort((a, b) => b.s - a.s || a.item.label.localeCompare(b.item.label)).slice(0, 80).map((x) => x.item);
  }
  function files(q) {
    q = q.trim();
    if (q.length < 2) return [{ kind: "hint", label: "Type part of a file or folder name", right: "" }];
    if (fileRanFor !== q) return fileHits.length ? fileHits : [{ kind: "hint", label: "Searching…", right: "" }];
    return fileHits.length ? fileHits : [{ kind: "hint", label: "No files match", right: "" }];
  }

  // ---- settings and actions (:) ----
  // Anything that closes apps (log out, reboot, shut down) goes through the
  // session menu, which asks for a second Enter.
  readonly property var actions: [
    { id: "dark", label: "Dark mode", keys: "theme light mode appearance", state: () => Theme.themeName === "dark",
      run: () => Quickshell.execDetached(["datum", "mode", "toggle"]) },
    { id: "wifi", label: "Wi-Fi", keys: "wireless network wlan radio", state: () => Network.wifiEnabled,
      run: () => Network.setWifi(!Network.wifiEnabled) },
    { id: "mute", label: "Mute sound", keys: "audio volume speaker silence", state: () => Audio.muted,
      run: () => Audio.toggleMute(Audio.sink) },
    { id: "mic", label: "Mute microphone", keys: "input mic record", state: () => Audio.source?.audio?.muted ?? false,
      run: () => Audio.toggleMute(Audio.source) },
    { id: "focus", label: "Focus mode", keys: "quiet calm concentrate distraction", state: () => Quiet.focusMode,
      run: () => { Quiet.focusMode = !Quiet.focusMode; } },
    { id: "dnd", label: "Do not disturb", keys: "notifications quiet focus silence", state: () => Notifs.dnd,
      run: () => { Notifs.dnd = !Notifs.dnd; } },
    { id: "clear", label: "Clear notification history", keys: "notifications", right: "System", run: () => Notifs.clearHistory() },
    { id: "clipwipe", label: "Clear clipboard history", keys: "clipboard copy paste history cliphist", right: "System", confirm: true, run: () => Clipboard.wipe() },
    { id: "night", label: "Night filter", keys: "night light warm color temperature blue", state: () => Night.enabled,
      run: () => { Night.enabled = !Night.enabled; } },
    { id: "tour", label: "Show the first-run tour", keys: "welcome intro help keys setup", right: "Help", run: () => { Ui.tourOpen = true; } },
    { id: "settings", label: "DATUM Settings", keys: "preferences appearance configure options", right: "App", run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings"]) },
    { id: "update", label: "DATUM updates", keys: "version upgrade new release about", right: Updates.available ? Updates.latest : Updates.current, run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings", "about"]) },
    { id: "bri", label: "Brightness panel", keys: "backlight screen dim night", right: "Panel", run: () => Ui.openPanel("brightness") },
    { id: "disp", label: "Display panel", keys: "monitor screen resolution refresh scale", right: "Panel", run: () => Ui.openPanel("display") },
    { id: "net", label: "Network panel", keys: "wifi ethernet vpn interfaces", right: "Panel", run: () => Ui.openPanel("network") },
    { id: "audio", label: "Audio panel", keys: "volume output streams mixer", right: "Panel", run: () => Ui.openPanel("audio") },
    { id: "bat", label: "Battery panel", keys: "power charge profile", right: "Panel", run: () => Ui.openPanel("battery") },
    { id: "saver", label: "Power profile: Saver", keys: "battery power saving profile", state: () => PowerProfiles.profile === PowerProfile.PowerSaver,
      run: () => { PowerProfiles.profile = PowerProfile.PowerSaver; } },
    { id: "balanced", label: "Power profile: Balanced", keys: "battery power profile", state: () => PowerProfiles.profile === PowerProfile.Balanced,
      run: () => { PowerProfiles.profile = PowerProfile.Balanced; } },
    { id: "performance", label: "Power profile: Performance", keys: "battery power profile fast", state: () => PowerProfiles.profile === PowerProfile.Performance,
      run: () => { PowerProfiles.profile = PowerProfile.Performance; } },
    { id: "cal", label: "Calendar", keys: "date month week", right: "Panel", run: () => Ui.openPanel("calendar") },
    { id: "lock", label: "Lock", keys: "screen session", right: "Session", run: () => Quickshell.execDetached(["loginctl", "lock-session"]) },
    { id: "suspend", label: "Suspend", keys: "sleep session", right: "Session", run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
    { id: "session", label: "Log out, reboot, shut down…", keys: "session power exit restart poweroff", right: "Session", run: () => { Ui.sessionOpen = true; } },
    { id: "im", label: "Restart input method (fcitx5)", keys: "typing lag keyboard ime slow keys", right: "System", run: () => Run.cmd(["fcitx5", "-d", "--replace"]) },
    { id: "reload", label: "Reload Hyprland config", keys: "hyprland restart refresh", right: "System", run: () => Quickshell.execDetached(["hyprctl", "reload"]) },
    { id: "shell", label: "Restart DATUM shell", keys: "quickshell reload bar", right: "System", run: () => Quickshell.execDetached(["sh", "-c", "sleep 0.2; pkill -f '^qs -c datum$'"]) },
  ]
  // Typed values: ":vol 40", ":bri 60" set the number directly.
  function setters(q) {
    const m = q.match(/^(vol|volume|bri|brightness)\s*(\d{1,3})$/);
    if (!m) return [];
    const n = Math.min(100, parseInt(m[2]));
    return m[1].startsWith("v")
      ? [{ kind: "action", label: "Set volume to " + n, right: "Now " + Audio.volume, action: { id: "setvol", run: () => Audio.setVolume(Audio.sink, n) } }]
      : [{ kind: "action", label: "Set brightness to " + n, right: "Now " + Brightness.primaryValue, action: { id: "setbri", run: () => Brightness.setPrimary(n) } }];
  }
  function settings(q) {
    q = q.trim().toLowerCase();
    return setters(q).concat(actions
      .map((a, i) => ({ a, i, s: q === "" ? 1 : score(q, { name: a.label, keywords: a.keys.split(" ") }) }))
      .filter((x) => x.s > 0)
      .sort((x, y) => y.s - x.s || x.i - y.i)   // list order on ties
      .map((x) => ({ kind: "action", key: "action:" + x.a.id, armed: root.armed === x.a.id, label: (root.armed === x.a.id ? "Press again: " : "") + x.a.label,
                       right: x.a.state ? (x.a.state() ? "On" : "Off") : x.a.right, action: x.a })));
  }
  // An action with confirm: true runs on the second Enter only.
  // It disarms after 3 s, like the session menu.
  property string armed: ""
  onArmedChanged: if (armed) disarm.restart()
  Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }

  // ---- clipboard history (#) ----
  // Newest first. Enter copies the entry back, Shift+Delete removes it.
  function clipboard(q) {
    q = q.trim().toLowerCase();
    if (!Clipboard.ready) return [{ kind: "hint", label: "Reading…", right: "" }];
    const hits = Clipboard.items.filter((c) => q === "" || c.text.toLowerCase().includes(q));
    if (!hits.length) return [{ kind: "hint", label: Clipboard.items.length ? "Nothing matches" : "Nothing copied yet", right: "" }];
    return hits.slice(0, 200).map((c, i) => {
      const img = c.text.startsWith("[[ binary data");
      return { kind: "clip", label: img ? "Image " + c.text.replace(/^\[\[ binary data\s*|\s*\]\]$/g, "") : c.text.replace(/\s+/g, " ").trim(),
               right: i === 0 && q === "" ? "Now" : img ? "Image" : "", clip: c, key: "clip:" + c.id };
    });
  }

  // Returns [{ kind: "app"|"calc"|"cmd"|"file"|"action"|"clip"|"hint"|"head", label, right, ... }]
  // "head" is a section name: it is never selected.
  function query(text) {
    const t = text.trim();
    if (t.startsWith("/")) return files(t.slice(1));
    if (t.startsWith(":")) return settings(t.slice(1));
    if (t.startsWith("=")) return calc(t.slice(1));
    if (t.startsWith("#")) return clipboard(t.slice(1));
    if (t.startsWith(">")) {
      const cmd = t.slice(1).trim();
      return cmd === "" ? [{ kind: "hint", label: "Type a shell command", right: "" }]
                        : [{ kind: "cmd", label: cmd, right: "Run" }, { kind: "cmdterm", label: cmd, right: "Run in ghostty" }];
    }
    const q = t.toLowerCase();
    const seen = new Set();
    const list = root.apps
      .map((e) => ({ e, s: score(q, e) }))
      .filter((x) => x.s > 0)
      .map((x) => ({ e: x.e, n: counts[x.e.id] || 0, s: x.s + (q === "" ? 0 : Math.min(counts[x.e.id] || 0, 50) * 4) }))
      .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
      .filter((x) => { const k = x.e.name.toLowerCase(); if (seen.has(k)) return false; seen.add(k); return true; });
    const item = (x) => ({ kind: "app", label: x.e.name, right: kindOf(x.e), entry: x.e, match: q });
    if (q !== "") return list.map(item);
    // Nothing typed: the four apps opened most, then the rest from A to Z.
    const top = list.filter((x) => x.n > 0).sort((a, b) => b.n - a.n).slice(0, 4);
    if (!top.length) return list.map(item);
    return [{ kind: "head", label: "Used most", right: "" }].concat(top.map(item),
           [{ kind: "head", label: "All apps", right: "" }], list.filter((x) => !top.includes(x)).map(item));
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
    case "app": bump(item.entry.id); Run.app(item.entry); return true;
    case "calc": Quickshell.execDetached(["wl-copy", item.value]); return true;
    case "cmd": Run.cmd(["sh", "-c", item.label]); return true;
    case "cmdterm": Run.cmd(["ghostty", "-e", "sh", "-c", item.label + "; exec $SHELL"]); return true;
    case "file": Run.cmd(["xdg-open", item.value]); return true;
    case "action":
      if (item.action.confirm && armed !== item.action.id) { armed = item.action.id; return false; }
      if (item.action.confirm) Sounds.play("confirm");
      armed = ""; item.action.run(); return true;
    case "clip": Clipboard.copy(item.clip); return true;
    }
    return false;
  }
  // Shift+Enter on a file opens the folder that contains it.
  function runAlt(item) {
    if (item?.kind !== "file") return run(item);
    Run.cmd(["xdg-open", item.value.slice(0, item.value.lastIndexOf("/")) || "/"]);
    return true;
  }
}
