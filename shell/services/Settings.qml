pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// DATUM look and behavior settings, shared by the shell and the Settings app.
// File: ~/.config/datum/settings.json (user-editable, versioned). Both
// processes watch it, so a change in Settings shows in the shell at once.
// Missing keys fall back to the defaults below.
Singleton {
  id: root
  readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/datum"
  readonly property var defaults: ({
    version: 1,
    // wallpaper: a picture file, or "" for the dark glass. scrim: a dark band
    // at the top and the bottom, so the bar and the widgets read on any picture.
    desktop: { clock: true, system: true, sun: true, media: true, wallpaper: "", scrim: true },
    // face: text font, "geist" | "sometype" | an installed font. mono: font for
    // labels and numbers, "" follows face.
    // appColors: apps follow the mode (apps/).
    look: { face: "geist", mono: "", appColors: true, reduceMotion: false },
    bar: { side: "top", shape: "strip" },   // side: top | left; shape (top only): strip | ruler | pills
    displays: { primary: "" },
    notifications: {
      auto: { fullscreen: true, sharing: true, mirror: true },
      schedule: { on: false, from: "22:00", to: "07:00" },
      history: 50,
      muted: [],                  // app names whose popups go straight to history
    },
    sound: { ui: false },             // interface sounds (tick, confirm, error)
    // Clock "24" | "12"; date order; week start "monday" | "sunday".
    time: { clock: "24", date: "dd.MM.yy", weekStart: "monday", weekNumbers: true },
    // Place for the sun path, calendar daylight and night schedule:
    // "zone" uses the time zone's reference city; "manual" uses lat, lon.
    place: { mode: "zone", lat: 0, lon: 0, name: "" },
    updates: { check: true, seen: "" },   // look once a day; the version already announced
    power: { dim: 270, lock: 300, off: 330, suspend: 0, low: 15, critical: 5 },   // seconds, 0 = never (no idle sleep)
  })
  property var data: ({})

  // value("desktop.clock")
  function value(key) {
    let a = data, b = defaults;
    for (const k of key.split(".")) { a = a?.[k]; b = b?.[k]; }
    return a ?? b;
  }
  // A write from this process: key, value before, value after.
  signal written(string key, var before, var after)
  function set(key, v) {
    const before = value(key);
    const next = JSON.parse(JSON.stringify(data));
    next.version = defaults.version;
    const ks = key.split("."); let o = next;
    for (const k of ks.slice(0, -1)) { if (typeof o[k] !== "object" || o[k] === null) o[k] = {}; o = o[k]; }
    o[ks[ks.length - 1]] = v;
    data = next;
    file.setText(JSON.stringify(next, null, 2) + "\n");
    written(key, before, v);
  }

  readonly property bool clockWidget: value("desktop.clock")
  readonly property bool systemWidget: value("desktop.system")
  readonly property bool sunWidget: value("desktop.sun")
  readonly property bool mediaWidget: value("desktop.media")
  readonly property string wallpaper: value("desktop.wallpaper") || ""
  readonly property bool scrim: value("desktop.scrim")
  readonly property bool wallpaperMode: wallpaper !== ""

  FileView {
    id: file
    path: root.dir + "/settings.json"
    blockLoading: true
    // Write in place: an atomic rename would drop the other process's
    // file watch, and the shell would stop seeing changes.
    atomicWrites: false
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { root.data = JSON.parse(text()); } catch (e) { console.warn("datum: bad settings.json", e); } }
  }
  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dir])
}
