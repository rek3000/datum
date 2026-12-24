pragma Singleton
import QtQuick
import Quickshell

// The status line at the bottom of the Settings window: what just changed,
// with UNDO for 6 s, or the progress of a slow action ("Joining …").
// `row` is the SettingRow the pointer or keyboard is on, so a change can
// be named after it.
Singleton {
  id: root
  property string text: ""
  property var undoFn: null
  property bool busy: false
  property var row: null
  property var popup: null         // the open dropdown, if any
  property Item overlay: null      // window layer the dropdown list goes in
  // Unsaved edits a page holds until SAVE: { text, save(), discard() }.
  property var draft: null
  property string key: ""          // settings.json key of the change, if any
  property var first               // value before a run of writes to `key`

  function show(t, undo, k) {
    text = t; undoFn = undo ?? null; busy = false; key = k ?? "";
    clear.restart();
  }
  function progress(t) { text = t; undoFn = null; busy = true; key = ""; clear.stop(); }
  function undo() {
    const f = undoFn; if (!f) return;
    undoFn = null; key = "";
    suppress = true; f(); suppress = false;
    text = "Undone"; clear.restart();
  }
  property bool suppress: false
  Timer { id: clear; interval: 6000; onTriggered: { root.undoFn = null; root.key = ""; if (!root.busy) root.text = ""; } }
}
