import QtQuick
import Quickshell
import "shot"

// Screenshot helper process (a second, short-lived Quickshell instance). DATUM_SHOT=region|screen. Quits when done.
ShellRoot {
  Screenshot {
    Component.onCompleted: mode = Quickshell.env("DATUM_SHOT") === "screen" ? "screen" : "region"
    onDone: Qt.callLater(Qt.quit)
  }
}
