pragma Singleton
import QtQuick
import Quickshell

// Starts other programs. The shell's own Qt settings (software drawing, the
// interface size) must not reach them: a KDE app would draw slowly and too big.
Singleton {
  readonly property var clean: ({ QT_QUICK_BACKEND: null, QT_SCALE_FACTOR: null, DATUM_SETTINGS_PAGE: null })
  function cmd(command) { Quickshell.execDetached({ command: command, environment: clean }); }
  function app(entry) { Quickshell.execDetached({ command: entry.command, workingDirectory: entry.workingDirectory, environment: clean }); }
}
