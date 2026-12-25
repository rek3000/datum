pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history (cliphist). The shell owns the watcher, so it starts and
// stops with the DATUM session and never runs under Plasma (Plasma has
// Klipper). The store lives in $XDG_RUNTIME_DIR: memory only, gone at log
// out, like notification history. Copies that a password manager marks as
// sensitive (CLIPBOARD_STATE=sensitive, wl-clipboard 2.2+) are never kept.
// The launcher shows the list with the # prefix.
Singleton {
  id: root
  readonly property string db: Quickshell.env("DATUM_CLIP_DB") || (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/datum/clipboard.db"
  readonly property int maxItems: 200
  property var items: []           // [{ id, text }], newest first
  property bool ready: false

  function cliphist(args) { return ["cliphist", "-db-path", db, "-max-items", String(maxItems)].concat(args); }

  // Text and images; respawns if wl-paste exits (for example a compositor
  // restart while the shell lives on). A watcher left over from a killed
  // shell is stopped first, so each copy is stored once.
  Process {
    id: watch
    running: true
    command: ["sh", "-c", 'pkill -f "^wl-paste --watch .* -db-path $1 " ; mkdir -p "$(dirname "$1")" && exec wl-paste --watch sh -c \'[ "$CLIPBOARD_STATE" = sensitive ] && exit 0; exec "$@"\' sh cliphist -db-path "$1" -max-items "$2" store',
              "sh", root.db, String(root.maxItems)]
    onExited: respawn.restart()
  }
  Timer { id: respawn; interval: 2000; onTriggered: watch.running = true }

  // Read the list on demand (the launcher calls refresh when # is typed).
  function refresh() { if (!lister.running) lister.running = true; }
  Process {
    id: lister
    command: root.cliphist(["list"])
    stdout: StdioCollector {
      onStreamFinished: {
        root.items = text.split("\n").filter((l) => l.includes("\t")).map((l) => {
          const t = l.indexOf("\t");
          return { id: l.slice(0, t), text: l.slice(t + 1) };
        });
        root.ready = true;
      }
    }
  }

  // Copy an entry back to the clipboard.
  function copy(item) {
    Quickshell.execDetached(["sh", "-c", 'printf "%s\\t%s" "$1" "$2" | cliphist -db-path "$3" decode | wl-copy', "sh", item.id, item.text, db]);
  }
  function remove(item) {
    deleter.command = ["sh", "-c", 'printf "%s\\t%s\\n" "$1" "$2" | cliphist -db-path "$3" delete', "sh", item.id, item.text, db];
    deleter.running = true;
  }
  function wipe() { deleter.command = root.cliphist(["wipe"]); deleter.running = true; }
  Process { id: deleter; onExited: root.refresh() }

  // Image preview for the launcher: the selected image entry is decoded
  // into one file next to the store (memory backed, gone at log out); the
  // previous preview file is removed. previewPath is set when it is ready.
  property string previewId: ""
  property string previewPath: ""
  property var previewItem: null
  function isImage(item) { return !!item && item.text.startsWith("[[ binary data"); }
  function preview(item) {
    if (!isImage(item)) { previewId = ""; previewPath = ""; previewItem = null; return; }
    if (item.id === previewId) return;
    previewId = item.id; previewItem = item; previewPath = "";
    if (!decoder.running) decode();
  }
  // One decode at a time; a newer selection is decoded when this one ends.
  function decode() {
    const item = previewItem;
    decoder.forId = item.id;
    decoder.out = db.replace(/[^/]*$/, "") + "clip-" + item.id + ".img";
    decoder.command = ["sh", "-c", 'rm -f "${4%/*}"/clip-*.img; printf "%s\\t%s" "$1" "$2" | cliphist -db-path "$3" decode > "$4"; echo ok', "sh", item.id, item.text, db, decoder.out];
    decoder.running = true;
  }
  Process {
    id: decoder
    property string out: ""
    property string forId: ""
    stdout: StdioCollector {
      onStreamFinished: {
        if (decoder.forId === root.previewId) root.previewPath = decoder.out;
        else if (root.previewItem) Qt.callLater(root.decode);
      }
    }
  }
}
