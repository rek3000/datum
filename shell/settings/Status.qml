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
  // Named state for the StateCell in front of the text (design-v3 board
  // 12): "" (none), "busy", "connecting", "done", "error".
  property string kind: ""
  property var row: null
  property var popup: null         // the open dropdown, if any
  property Item overlay: null      // window layer the dropdown list goes in
  // Unsaved edits a page holds until SAVE: { text, save(), discard() }.
  property var draft: null
  property string key: ""          // settings.json key of the change, if any
  property var first               // value before a run of writes to `key`

  function show(t, undo, k) {
    text = t; undoFn = undo ?? null; busy = false; key = k ?? ""; kind = "";
    clear.restart();
  }
  function progress(t, k2) { text = t; undoFn = null; busy = true; key = ""; kind = k2 ?? "busy"; clear.stop(); }
  function done(t) { show(t); kind = "done"; }
  function fail(t) { show(t); kind = "error"; }
  function undo() {
    const f = undoFn; if (!f) return;
    undoFn = null; key = "";
    suppress = true; f(); suppress = false;
    text = "Undone"; clear.restart();
  }
  property bool suppress: false
  Timer { id: clear; interval: 6000; onTriggered: { root.undoFn = null; root.key = ""; if (!root.busy) { root.text = ""; root.kind = ""; } } }
}
