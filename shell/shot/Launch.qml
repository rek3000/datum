import QtQuick
import Quickshell
import Quickshell.Io

// IPC entry for screenshots: starts the helper (screenshot.qml).
//   qs -c datum ipc call screenshot <mode>
//   pick (Print), region (Meta+Shift+Print), window (Meta+Print),
//   cursor (Meta+Ctrl+Print), screen (Alt+Print), all (Shift+Print)
Scope {
  function start(mode) {
    if (helper.running) return;      // one at a time
    helper.environment = { DATUM_SHOT: mode, QT_SCALE_FACTOR: null };
    helper.running = true;
  }
  Process { id: helper; command: ["qs", "-p", Quickshell.shellPath("screenshot.qml")] }
  IpcHandler {
    target: "screenshot"
    function pick(): void { start("pick"); }
    function region(): void { start("region"); }
    function window(): void { start("window"); }
    function cursor(): void { start("cursor"); }
    function screen(): void { start("screen"); }
    function all(): void { start("all"); }
  }
}
