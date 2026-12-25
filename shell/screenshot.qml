import QtQuick
import Quickshell
import "shot"

// Screenshot helper process (a second, short-lived Quickshell instance).
// DATUM_SHOT=pick|region|window|cursor|screen|all. Quits when done.
ShellRoot {
  Screenshot {
    Component.onCompleted: {
      const m = Quickshell.env("DATUM_SHOT") ?? "";
      start(["pick", "region", "window", "cursor", "screen", "all"].includes(m) ? m : "pick");
    }
    onDone: Qt.callLater(Qt.quit)
  }
}
