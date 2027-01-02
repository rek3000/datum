pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Shared UI state between surfaces (bar opens the session menu, etc.).
Singleton {
  id: root
  property bool sessionOpen: false
  property bool locked: false         // set by lock/Lock.qml; the desktop pauses behind it
  property bool tourOpen: false       // first-run tour (tour/Tour.qml)
  // Ask the primary bar to open a panel: "network" | "audio" | "calendar" | "brightness" | "display" | "battery".
  signal openPanel(string name)

}
