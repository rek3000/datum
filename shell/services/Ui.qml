pragma Singleton
import QtQuick
import Quickshell

// Shared UI state between surfaces (bar opens the session menu, etc.).
Singleton {
  property bool sessionOpen: false
  // Ask the primary bar to open a panel: "network" | "audio" | "calendar" | "brightness" | "display".
  signal openPanel(string name)
}
