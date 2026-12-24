import QtQuick
import "../theme"
import "../launcher"

// Launcher with a typed query, for snapshots.
Rectangle {
  width: 760; height: 520
  color: Theme.paper
  LauncherPanel {
    id: p
    anchors.centerIn: parent
    Component.onCompleted: p.text = "gho"
  }
}
