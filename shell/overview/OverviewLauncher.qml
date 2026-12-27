import QtQuick
import Quickshell
import Quickshell.Io

// Starts and stops the overview process (shell/overview.qml) for the shell.
// That process renders on the GPU, so window captures draw; it uses no
// memory while closed. Super+W runs `qs -c datum ipc call overview toggle`.
Scope {
  id: root
  readonly property string app: Quickshell.shellDir + "/overview.qml"

  Process {
    id: proc
    command: ["qs", "-p", root.app]
    // GPU path for this process only (the shell sets software). No size factor: the
    // overview works in the compositor's own pixels.
    environment: ({ QT_QUICK_BACKEND: null, QT_SCALE_FACTOR: null, DATUM_RENDERER: "gpu" })
  }
  Process { id: ctl }
  function call(fn) { ctl.command = ["qs", "-p", app, "ipc", "call", "overview", fn]; ctl.running = true; }

  IpcHandler {
    target: "overview"
    function toggle(): void { if (proc.running) root.call("close"); else proc.running = true; }
    function open(): void { if (!proc.running) proc.running = true; }
    function close(): void { if (proc.running) root.call("close"); }
  }
}
