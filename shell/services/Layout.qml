pragma Singleton
import QtQuick
import Quickshell

// Room taken by the primary screen's desktop display, in pixels from the
// bottom edge. The desktop writes it while its tiles can be seen; the OSD
// reads it so a volume change never covers the time. One writer, one reader.
Singleton {
  property int desktopBand: 0
}
