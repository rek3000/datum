import QtQuick
import "../theme"
import "../osd"

// OSD states for snapshots.
Rectangle {
  width: 360; height: 300
  color: Theme.paper
  Column {
    anchors.centerIn: parent
    spacing: 16
    OsdBox { label: "Volume"; value: 64 }
    OsdBox { label: "Volume · muted"; value: 64; muted: true }
    OsdBox { label: "Brightness"; value: 100 }
  }
}
