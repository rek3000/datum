import QtQuick
import Quickshell
import Quickshell.Io

// IPC entry for screenshots: starts the helper (screenshot.qml).
//   qs -c datum ipc call screenshot region   (Print)
//   qs -c datum ipc call screenshot screen   (Shift+Print, focused monitor)
Scope {
  function start(mode) {
    if (helper.running) return;      // one at a time
    helper.environment = { DATUM_SHOT: mode };
    helper.running = true;
  }
  Process { id: helper; command: ["qs", "-p", Quickshell.shellPath("screenshot.qml")] }
  IpcHandler {
    target: "screenshot"
    function region(): void { start("region"); }
    function screen(): void { start("screen"); }
  }
}
