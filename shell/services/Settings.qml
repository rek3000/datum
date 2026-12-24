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
    desktop: { numeral: true, clock: true, system: true, media: true },
    displays: { primary: "" },
  })
  property var data: ({})

  // value("desktop.numeral")
  function value(key) {
    let a = data, b = defaults;
    for (const k of key.split(".")) { a = a?.[k]; b = b?.[k]; }
    return a ?? b;
  }
  function set(key, v) {
    const next = JSON.parse(JSON.stringify(data));
    next.version = defaults.version;
    const ks = key.split("."); let o = next;
    for (const k of ks.slice(0, -1)) { if (typeof o[k] !== "object" || o[k] === null) o[k] = {}; o = o[k]; }
    o[ks[ks.length - 1]] = v;
    data = next;
    file.setText(JSON.stringify(next, null, 2) + "\n");
  }

  readonly property bool numeral: value("desktop.numeral")
  readonly property bool clockWidget: value("desktop.clock")
  readonly property bool systemWidget: value("desktop.system")
  readonly property bool mediaWidget: value("desktop.media")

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
