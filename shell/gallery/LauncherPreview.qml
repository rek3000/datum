import QtQuick
import "../theme"
import "../launcher"

// Launcher with a typed query and a scrolled selection, for snapshots.
Rectangle {
  width: 760; height: 600
  color: Theme.paper
  LauncherPanel {
    id: p
    anchors.centerIn: parent
    enabled: false   // never take keyboard focus from the user during snapshots
    Component.onCompleted: p.text = "s"
  }
  // After the app list has loaded, move the selection below the fold.
  Timer { interval: 2500; running: true; onTriggered: { for (let i = 0; i < 10; i++) p.step(1); } }
}
