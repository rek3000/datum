pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop panel backlight through brightnessctl. sysfs has no change events,
// so the key binds call `qs -c datum ipc call osd brightness` after changing it.
Singleton {
  id: root
  property int percent: -1          // -1: no backlight found
  signal changed()

  function refresh() { if (!proc.running) proc.running = true; }

  Process {
    id: proc
    command: ["brightnessctl", "-m"]   // amdgpu_bl2,backlight,65535,100%,65535
    stdout: StdioCollector {
      onStreamFinished: {
        const p = parseInt((text.split(",")[3] || "").replace("%", ""));
        if (!isNaN(p)) { root.percent = p; root.changed(); }
      }
    }
  }
  Component.onCompleted: refresh()
}
