pragma Singleton
import QtQuick
import Quickshell

// Which hover tip shows: one at a time. The first waits half a second; while
// the pointer moves on to the next item, that tip shows at once. A click, a
// scroll or a key puts the tip away until the pointer comes back.
Singleton {
  id: root
  property var current: null       // the Tip (or HistoryTip) on the screen
  property var pending: null
  function enter(t) {
    if (current === t) return;
    if (current || warm.running) { wait.stop(); pending = null; current = t; }
    else { pending = t; wait.restart(); }
  }
  function leave(t) {
    if (pending === t) { pending = null; wait.stop(); }
    if (current === t) { current = null; warm.restart(); }
  }
  function dismiss() { wait.stop(); warm.stop(); pending = null; current = null; }
  Timer { id: wait; interval: 500; onTriggered: { root.current = root.pending; root.pending = null; } }
  Timer { id: warm; interval: 300 }
}
