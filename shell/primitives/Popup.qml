pragma Singleton
import QtQuick
import Quickshell

// The open dropdown, if any: only one at a time, and it takes the keys.
Singleton {
  id: root
  property var current: null
  property Item layer: null        // window layer for lists that float (Settings)
  function close() { if (current) current.open = false; }
  // Returns false for a key that it does not use.
  function key(k) {
    if (!current) return false;
    // Letter and digit codes are ASCII. J and K move in a short list; a space
    // counts only inside a word ("Noto Sans").
    const c = k >= 0x20 && k < 0x7f ? String.fromCharCode(k).toLowerCase() : "";
    const word = current.typed !== "" || current.options.length > 11;
    if (c === " " ? current.typed !== "" && current.options.some((o) => o.toLowerCase().startsWith(current.typed + c)) : c !== "" && (word || !"jk".includes(c)))
      if (current.type(c)) return true;
    if (k === Qt.Key_Escape) close();
    else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Left) current.move(-1);
    else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Right) current.move(1);
    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) current.accept();
    else return false;
    return true;
  }
}
