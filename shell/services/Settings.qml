pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme/settings-schema.js" as Schema

// DATUM look and behavior settings, shared by the shell and the Settings app.
// File: ~/.config/datum/settings.json. Its schema (keys, defaults, types,
// ranges) lives in rust/datum-core/src/schema.rs and is generated into
// settings-schema.js by `datumctl schema js`.
//
// Reads: value(key) always returns a valid value (a bad stored value falls
// back to the default). Writes: set(key, v) checks the value against the
// schema, updates the local copy at once, and asks datumctl to write the file
// under a lock (read, merge one key, rename). So two processes writing at the
// same time cannot lose each other's keys, and the file is never half written.
Singleton {
  id: root
  readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/datum"
  readonly property string path: dir + "/settings.json"
  readonly property var defaults: Schema.defaults()
  property var data: ({})
  // Last rejected write: {key, error}. Cleared on the next good one.
  property string lastError: ""

  // value("desktop.clock")
  function value(key) {
    const spec = Schema.KEYS[key];
    if (!spec) return undefined;
    const have = Schema.getPath(root.data, key);
    const r = have === undefined ? {ok: false} : Schema.check(spec["kind"], have);
    const out = r.ok ? r.value : spec["default"];
    // Objects and lists come back as a copy: a caller cannot change the schema.
    return out !== null && typeof out === "object" ? JSON.parse(JSON.stringify(out)) : out;
  }

  // A write from this process: key, value before, value after.
  signal written(string key, var before, var after)
  // A write the schema refused.
  signal rejected(string key, string error)

  // Returns true when the value was accepted.
  function set(key, v) {
    const before = root.value(key);
    const r = Schema.validate(key, v);
    if (!r.ok) {
      root.lastError = r.error;
      console.warn("datum: setting rejected:", r.error);
      root.rejected(key, r.error);
      return false;
    }
    let next = JSON.parse(JSON.stringify(root.data));
    if (next === null || typeof next !== "object" || Array.isArray(next)) next = {};
    Schema.setPath(next, key, r.value);
    root.data = next;
    root.lastError = "";
    queue.push({ key: key, value: r.value });
    flush();
    written(key, before, r.value);
    return true;
  }

  // Writes run one at a time, in order. datumctl does the locked merge.
  property var queue: []
  function flush() {
    if (writer.running || root.queue.length === 0) return;
    const w = root.queue.shift();
    writer.command = ["datumctl", "settings", "set", w.key, JSON.stringify(w.value)];
    writer.running = true;
  }
  Process {
    id: writer
    stderr: StdioCollector { id: err; onStreamFinished: if (text.trim() !== "") console.warn("datumctl:", text.trim()) }
    onExited: (code) => {
      // No datumctl on this machine: write the whole document in place.
      if (code === 127) { fallback.setText(JSON.stringify(root.data, null, 2) + "\n"); root.queue = []; }
      flush();
    }
  }
  // Fallback writer for installs without the Rust tool.
  FileView {
    id: fallback
    path: root.path
    blockLoading: true
    atomicWrites: false
    watchChanges: false
    printErrors: false
  }

  readonly property bool clockWidget: value("desktop.clock")
  readonly property bool systemWidget: value("desktop.system")
  readonly property bool sunWidget: value("desktop.sun")
  readonly property bool mediaWidget: value("desktop.media")
  readonly property string wallpaper: value("desktop.wallpaper") || ""
  readonly property bool scrim: value("desktop.scrim")
  readonly property bool wallpaperMode: wallpaper !== ""
  // Look values for the Theme tokens (one reader, no second parser).
  readonly property string face: value("look.face") || "geist"
  readonly property string mono: value("look.mono") || ""
  readonly property bool reduceMotion: value("look.reduceMotion") === true
  readonly property string barSide: value("bar.side") || "top"
  readonly property string barShape: value("bar.shape") || "bar"

  FileView {
    id: file
    path: root.path
    blockLoading: true
    watchChanges: true
    printErrors: false
    // datumctl writes by rename, which can drop a file watch. The timer below
    // re-reads the small file once a second; a change is applied only when
    // the text differs, so nothing churns.
    onFileChanged: reload()
    onLoaded: {
      let doc;
      try { doc = JSON.parse(text()); } catch (e) { console.warn("datum: bad settings.json", e); return; }
      doc = Schema.migrate(doc);
      const norm = Schema.normalise(doc);
      if (JSON.stringify(norm) === JSON.stringify(root.data)) return;
      root.data = norm;
    }
  }
  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: file.reload()
  }
  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dir])
}
