//@ pragma UseQApplication
import QtQuick
import Quickshell
import "overview"

// DATUM overview as its own process. The shell renders with Qt Quick's
// software backend to save memory, and that backend draws window captures
// blank, so the overview runs GPU-rendered here and only while open.
// OverviewLauncher in the shell starts it (Super+Tab) and closes it.
ShellRoot {
  Overview {
    open: true
    onClosed: Qt.callLater(Qt.quit)
  }
}
