pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Host facts shown on the lock screen and widgets. All real data.
Singleton {
  // Snapshots go into the repo: they never show the real user or host.
  readonly property bool demo: (Quickshell.env("DATUM_SNAPSHOT") ?? "") !== ""
  readonly property string user: demo ? "user" : Quickshell.env("USER") ?? ""
  readonly property string host: demo ? "datum" : hostFile.text().trim()
  property int uptimeSec: 0
  readonly property string uptime: {
    const h = Math.floor(uptimeSec / 3600), m = Math.floor(uptimeSec % 3600 / 60);
    return h > 0 ? h + " h " + m + " min" : m + " min";
  }

  FileView { id: hostFile; path: "/etc/hostname"; blockLoading: true }
  FileView { id: upFile; path: "/proc/uptime"; blockLoading: true }
  Timer {
    interval: 30000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: { upFile.reload(); uptimeSec = Math.floor(parseFloat(upFile.text().split(" ")[0]) || 0); }
  }
}
