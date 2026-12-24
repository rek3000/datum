//@ pragma UseQApplication
import QtQuick
import Quickshell
import "theme"
import "bar"
import "gallery"
import "notify"

// DATUM entry point.
//   qs -p shell                         bar on every screen
//   DATUM_GALLERY=1 qs -p shell         primitives gallery window
//   DATUM_SNAPSHOT=/dir qs -p shell     render gallery in light and dark to PNG, then quit
ShellRoot {
  id: root
  readonly property string snapshotDir: Quickshell.env("DATUM_SNAPSHOT") ?? ""
  readonly property bool galleryMode: snapshotDir !== "" || (Quickshell.env("DATUM_GALLERY") ?? "") !== ""

  Variants {
    model: root.galleryMode ? [] : Quickshell.screens
    Bar {}
  }

  // Notifications on the primary screen.
  LazyLoader {
    active: !root.galleryMode
    Popups { screenRef: Quickshell.screens.find((s) => s.name === "HDMI-A-1") ?? Quickshell.screens[0] }
  }

  LazyLoader {
    active: root.galleryMode
    FloatingWindow {
      id: win
      title: "DATUM gallery"
      implicitWidth: gallery.implicitWidth
      implicitHeight: gallery.implicitHeight
      color: Theme.paper
      Gallery { id: gallery; anchors.fill: parent }

      // Snapshot: light, then dark. Frames need a moment to settle after a mode switch.
      Timer {
        id: shot
        property var queue: ["light", "dark"]
        running: root.snapshotDir !== ""
        interval: 600
        onTriggered: {
          if (queue.length === 0) { Qt.quit(); return; }
          const mode = queue[0];
          if (Theme.themeName !== mode) { Theme.themeName = mode; restart(); return; }
          gallery.grabToImage((r) => {
            const path = root.snapshotDir + "/gallery-" + mode + ".png";
            console.log("datum: snapshot " + path + " " + r.saveToFile(path));
            queue = queue.slice(1);
            shot.restart();
          });
        }
      }
    }
  }
}
