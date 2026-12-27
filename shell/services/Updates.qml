pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// New versions of DATUM. scripts/update.sh does the work and writes
// update.json; the shell and Settings only read it. Nothing installs by itself.
Singleton {
  id: root
  property bool daily: false               // set by the shell: look once a day
  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum"
  property var info: ({})
  readonly property string current: file_.text().trim()
  readonly property string latest: info.latest ?? ""
  readonly property bool available: newer(latest, current)
  readonly property bool checking: checker.running
  readonly property bool updating: info.state === "updating" && now - (info.checked ?? 0) < 300
  readonly property real checked: info.checked ?? 0      // seconds since 1970
  property real now: Date.now() / 1000

  function newer(a, b) {
    const x = String(a).split(".").map(Number), y = String(b).split(".").map(Number);
    if (x.length !== 3 || x.some(isNaN)) return false;
    for (let i = 0; i < 3; i++) if (x[i] !== (y[i] ?? 0)) return x[i] > (y[i] ?? 0);
    return false;
  }
  readonly property string datum: Quickshell.env("HOME") + "/.local/bin/datum"
  function check() { if (!checker.running) checker.running = true; }
  // Detached: the update restarts the shell.
  function update() { Quickshell.execDetached(["setsid", "-f", datum, "update"]); }

  FileView { id: file_; path: Quickshell.shellPath("VERSION"); blockLoading: true; watchChanges: true; onFileChanged: reload(); printErrors: false }
  FileView {
    path: root.dir + "/update.json"
    watchChanges: true; printErrors: false; blockLoading: true
    onFileChanged: reload()
    onLoaded: { try { root.info = JSON.parse(text()); root.now = Date.now() / 1000; } catch (e) {} }
  }
  Process { id: checker; command: [root.datum, "update", "--check"] }

  // Once a day, while the shell runs. The first look waits for the network.
  Timer {
    interval: 120000; repeat: true
    running: root.daily && Settings.value("updates.check")
    onTriggered: { interval = 3600000; root.now = Date.now() / 1000; if (root.now - root.checked > 86400) root.check(); }
  }
  // One notice per version.
  onDailyChanged: notice()
  onAvailableChanged: notice()
  onLatestChanged: notice()
  function notice() {
    if (!daily || !available || Settings.value("updates.seen") === latest) return;
    Settings.set("updates.seen", latest);
    Quickshell.execDetached(["sh", "-c", 'r=$(notify-send -a DATUM -A default=Open -A open="See what is new" -A update=Update "$1" "$2"); case $r in "") ;; update) exec setsid -f "$HOME/.local/bin/datum" update ;; *) "$HOME/.local/bin/datum" settings about ;; esac', "sh", "DATUM " + latest + " is available", "You have " + current + ". Install it now, or later from Settings."]);
  }
}
