pragma Singleton
import QtQuick
import Quickshell

// The primary desktop exposes the height of its widget band, for the OSD to
// sit above it. The desktop owns the value; this only holds the reference.
Singleton {
  property var desktop: null
  readonly property int desktopBand: desktop ? desktop.band : 0
}
