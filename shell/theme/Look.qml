pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "settings-schema.js" as Schema

// The look values that Theme needs (font, motion, bar shape). One derived
// reader of settings.json through the same generated schema the Settings app
// uses; Theme stays a leaf (tokens only) and no longer parses settings.
// A small poll covers the rename datumctl writes by (the file watch alone can
// drop when a file is replaced).
Singleton {
  id: root
  readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/datum/settings.json"
  property var doc: ({})

  readonly property string face: value("look.face") || "geist"
  readonly property string mono: value("look.mono") || ""
  readonly property bool reduceMotion: value("look.reduceMotion") === true
  readonly property string barSide: value("bar.side") || "top"
  readonly property string barShape: value("bar.shape") || "bar"

  function value(key) {
    const spec = Schema.KEYS[key];
    if (!spec) return undefined;
    const have = Schema.getPath(root.doc, key);
    if (have === undefined) return spec["default"];
    const r = Schema.check(spec["kind"], have);
    return r.ok ? r.value : spec["default"];
  }

  FileView {
    id: file
    path: root.path
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        const next = Schema.normalise(Schema.migrate(JSON.parse(text())));
        if (JSON.stringify(next) === JSON.stringify(root.doc)) return;
        root.doc = next;
      } catch (e) { console.warn("datum: bad settings.json", e); }
    }
  }
  Timer { interval: 1000; running: true; repeat: true; onTriggered: file.reload() }
}
