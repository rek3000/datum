import QtQuick
import Quickshell
import Quickshell.Hyprland

// Loaded only inside Hyprland. See Compositor.qml.
Scope {
  signal configReloaded()
  signal monitorsChanged()
  readonly property int activeWorkspace: Hyprland.focusedWorkspace?.id ?? 1
  // Title of the focused window, only while it is on the focused workspace
  // (an empty workspace shows no title). Private windows show a fixed label.
  readonly property string activeTitle: {
    const w = Hyprland.activeToplevel;
    if (!w || w.workspace !== Hyprland.focusedWorkspace) return "";
    return Privacy.isPrivateTitle(w.title) ? "Private window" : (w.title ?? "");
  }
  // ---- automatic do-not-disturb inputs (same three as Plasma) ----
  // The focused window is fullscreen (mode 2; 1 is only maximized).
  readonly property bool fullscreenFocused: {
    const w = Hyprland.activeToplevel;
    return !!w && w.workspace === Hyprland.focusedWorkspace && (w.lastIpcObject?.fullscreen ?? 0) >= 2;
  }
  // A screencast (portal screen sharing) is running.
  property bool screencasting: false
  // Any monitor mirrors another.
  readonly property bool mirrored: Hyprland.monitors.values.some((m) => (m.lastIpcObject?.mirrorOf ?? "none") !== "none")

  Connections {
    target: Hyprland
    function onRawEvent(e) {
      switch (e.name) {
      case "screencast": screencasting = e.data.split(",")[0] === "1"; break;
      case "fullscreen": case "activewindowv2": case "workspacev2": case "focusedmonv2": case "closewindow":
        refreshSoon.restart(); break;
      case "configreloaded": configReloaded(); Hyprland.refreshMonitors(); break;
      case "monitoraddedv2": case "monitorremovedv2":
        Hyprland.refreshMonitors(); monitorsChanged(); break;
      }
    }
  }
  // lastIpcObject (fullscreen state) only updates on refresh; events come in bursts.
  Timer { id: refreshSoon; interval: 50; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); } }

  readonly property var workspaces: {
    const list = Hyprland.workspaces.values
      .filter((w) => w.id > 0)
      .map((w) => ({ id: w.id, label: w.id % 10 || w.id, active: w.id === activeWorkspace, urgent: w.urgent ?? false }));
    if (!list.some((w) => w.active)) list.push({ id: activeWorkspace, label: activeWorkspace % 10 || activeWorkspace, active: true, urgent: false });
    return list.sort((a, b) => a.id - b.id);
  }

  // dwm style (hypr/workspaces.lua): each screen has its own 1-9 (11-19 on the
  // second screen show as 1-9 too). Listed: as many as the user keeps
  // (workspaces.<screen>, 9 at first), also the empty ones, and more while a
  // higher one is in use.
  function workspacesOn(screen) {
    const mon = Hyprland.monitorFor(screen);
    if (!mon) return workspaces;
    const shown = mon.activeWorkspace?.id ?? 0, base = Math.floor(Math.max(0, shown) / 10) * 10;
    const here = Hyprland.workspaces.values.filter((w) => w.id > 0 && w.monitor === mon);
    const own = here.map((w) => w.id).concat(shown).filter((id) => id > base && id < base + 10).map((id) => id - base);
    const count = Math.max(1, Math.min(9, Settings.value("workspaces." + mon.name) ?? 9), ...own);
    const ids = new Set(Array.from({ length: count }, (_, i) => base + i + 1).concat(here.map((w) => w.id)));
    return [...ids].sort((a, b) => a - b).map((id) => {
      const w = here.find((h) => h.id === id);
      return { id, label: id % 10 || id, active: id === shown, urgent: w?.urgent ?? false, windows: (w?.toplevels.values.length ?? 0) > 0 };
    });
  }

  // The number of workspaces of a screen, 1 to 9.
  function countOn(screen) { return Math.min(9, workspacesOn(screen).filter((w) => w.id % 10 > 0).length); }
  function setCount(screen, n) { const mon = Hyprland.monitorFor(screen); if (mon) Settings.set("workspaces." + mon.name, Math.max(1, Math.min(9, n))); }
  function addWorkspace(screen) { setCount(screen, countOn(screen) + 1); }
  // Its windows join the workspace before it (hypr/workspaces.lua).
  function removeWorkspace(screen, id) {
    const n = countOn(screen);
    if (n < 2) return;
    setCount(screen, n - 1);
    Quickshell.execDetached(["hyprctl", "eval", 'require("datum.workspaces").remove(' + Number(id % 10) + ")"]);
  }

  // Hyprland 0.55+ takes Lua dispatchers; it wraps the string as hl.dispatch(<string>).
  function focusWorkspace(id) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + Number(id) + " })"); }
  function workspaceOn(screen) { return Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? activeWorkspace; }
  // PIDs of apps with a private or incognito window open. Titles update
  // live; PIDs come from the last IPC snapshot, refreshed when a private
  // window has none yet.
  readonly property var privateWindows: Hyprland.toplevels.values.filter((t) => Privacy.isPrivateTitle(t.title))
  readonly property var privatePids: privateWindows.map((t) => t.lastIpcObject?.pid).filter((p) => p > 0)
  readonly property bool pidsMissing: privateWindows.some((t) => !(t.lastIpcObject?.pid > 0))
  onPidsMissingChanged: if (pidsMissing) Hyprland.refreshToplevels()
  Component.onCompleted: Hyprland.refreshToplevels()

  // A fullscreen window covers the screen's active workspace (games,
  // video). Workspace IPC data refreshes on the fullscreen event.
  function coveredOn(screen) {
    const w = Hyprland.monitorFor(screen)?.activeWorkspace;
    return !!w && (w.lastIpcObject?.hasfullscreen ?? false);
  }
  // A tiled window hides the desktop, apart from blur behind a see-through one.
  function tiledOn(screen) {
    const w = Hyprland.monitorFor(screen)?.activeWorkspace;
    return !!w && w.toplevels.values.some((t) => !(t.lastIpcObject?.floating ?? false));
  }
  function emptyOn(screen) {
    const w = Hyprland.monitorFor(screen)?.activeWorkspace;
    return !w || w.toplevels.values.length === 0;
  }
  // The app of a window. icon is "" when the theme has none for it.
  function appOf(t) {
    DesktopEntries.applications.values;   // run again when the app list has loaded
    const c = String(t.wayland?.appId || t.lastIpcObject?.class || "");
    const entry = DesktopEntries.heuristicLookup(c);
    return { name: entry?.name || c.replace(/^.*\./, ""), icon: Quickshell.iconPath(entry?.icon || c.replace(/^steam_app_/, "steam_icon_"), true) };
  }
  // One entry per app.
  function appsOn(id) {
    const apps = {};
    for (const t of Hyprland.toplevels.values) {
      if (t.workspace?.id !== id) continue;
      const { name, icon } = appOf(t);
      if (!name) continue;
      const address = "address:0x" + String(t.address).replace(/^0x/, "");
      if (apps[name]) apps[name].windows.push(address);
      else apps[name] = { name, windows: [address], icon };
    }
    return Object.values(apps);
  }
  // A click on an app's icon: its window, and the next one on each new click.
  function focusNext(windows) {
    const now = "address:0x" + String(Hyprland.activeToplevel?.address ?? "").replace(/^0x/, "");
    Hyprland.dispatch('hl.dsp.focus({ window = "' + windows[(windows.indexOf(now) + 1) % windows.length] + '" })');
  }
  function sendWindows(windows, id) {
    for (const w of windows) Hyprland.dispatch("hl.dsp.window.move({ workspace = " + Number(id) + ', window = "' + w + '", follow = false })');
  }
  // Focus the newest window of an app (notification click). Names are
  // matched against the window class, case-insensitive: desktop entry
  // first, then the app name. Returns false when no window matches.
  function focusApp(names) {
    const want = names.filter((n) => !!n).map((n) => String(n).toLowerCase().replace(/\.desktop$/, ""));
    const cls = (t) => String(t.wayland?.appId ?? t.lastIpcObject?.class ?? "").toLowerCase();
    for (const n of want) {
      const hits = Hyprland.toplevels.values.filter((t) => { const c = cls(t); return c && (c === n || c.endsWith("." + n) || c.includes(n)); });
      if (hits.length) {
        Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + String(hits[hits.length - 1].address).replace(/^0x/, "") + '" })');
        return true;
      }
    }
    return false;
  }
  function dpms(on) { Hyprland.dispatch('hl.dsp.dpms("' + (on ? "on" : "off") + '")'); }
  function cycleWorkspace(delta) { Hyprland.dispatch('hl.dsp.focus({ workspace = "' + (delta > 0 ? "m+1" : "m-1") + '" })'); }
}
