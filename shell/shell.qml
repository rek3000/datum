//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "theme"
import "services"
import "bar"
import "gallery"
import "notify"
import "lock"
import "idle"
import "launcher"
import "osd"
import "desktop"
import "session"
import "shot"
import "overview"
import "tour"

// DATUM entry point.
//   qs -p shell                         bar on every screen
//   DATUM_GALLERY=1 qs -p shell         primitives gallery window
//   DATUM_SNAPSHOT=/dir qs -p shell     render gallery in light and dark to PNG, then quit
ShellRoot {
  id: root
  readonly property string snapshotDir: Quickshell.env("DATUM_SNAPSHOT") ?? ""
  readonly property bool galleryMode: snapshotDir !== "" || (Quickshell.env("DATUM_GALLERY") ?? "") !== ""
  // Start the colour matrix (night filter, software brightness) with the shell.
  readonly property bool ctmReady: galleryMode || Ctm.bin !== ""
  // Start the clipboard history watcher with the shell (not in gallery mode).
  readonly property bool clipboardReady: galleryMode || Clipboard.maxItems > 0

  Component.onCompleted: if (!galleryMode) { Updates.daily = true; Displays.tidy = true; }

  // One health endpoint: `datum update` and the rig use it instead of a panel
  // or lock method, so renaming those cannot break the update check.
  IpcHandler {
    target: "shell"
    function health(): string { return "ok"; }
  }

  Variants {
    model: root.galleryMode ? [] : Quickshell.screens
    Bar {}
  }

  // Wallpaper layer with the time, the system and now playing.
  Variants {
    model: root.galleryMode ? [] : Quickshell.screens
    Desktop {}
  }

  // Lock screen and idle policy. Never in gallery or snapshot mode.
  LazyLoader {
    active: !root.galleryMode
    Scope {
      Lock { id: lock }
      Idle { lockCtx: lock.ctx }
      Launcher {}
      Osd {}
      SessionMenu {}
      OverviewLauncher {}
      Tour {}
    }
  }

  // Screenshot tool (Spectacle's Print keys, hypr/binds.lua).
  LazyLoader { active: !root.galleryMode; Launch {} }

  // Notifications on the primary screen.
  LazyLoader {
    active: !root.galleryMode
    Popups { screenRef: Screens.primary }
  }

  LazyLoader {
    active: root.galleryMode
    FloatingWindow {
      id: win
      title: "DATUM gallery"
      implicitWidth: gallery.implicitWidth
      implicitHeight: gallery.implicitHeight
      color: Theme.paper
      Gallery { id: gallery; anchors.fill: parent; visible: shot.view === "gallery" }
      Item {
        visible: shot.view === "lock"
        anchors.fill: parent
        clip: true
        LockPreview { id: lockPreview }
      }
      LauncherPreview { id: launcherPreview; visible: shot.view === "launcher" }
      OsdPreview { id: osdPreview; visible: shot.view === "osd" }

      // Snapshot each view in light, then dark. Frames settle before each grab.
      Timer {
        id: shot
        property var queue: ["gallery:light", "gallery:dark", "lock:light", "lock:dark", "launcher:light", "launcher:dark", "osd:light", "osd:dark"]
        readonly property string view: queue.length ? queue[0].split(":")[0] : "gallery"
        running: root.snapshotDir !== ""
        interval: 900
        onTriggered: {
          if (queue.length === 0) { Qt.quit(); return; }
          const [v, mode] = queue[0].split(":");
          if (Theme.themeName !== mode) { Theme.forceMode = mode; restart(); return; }
          const target = v === "lock" ? lockPreview : v === "launcher" ? launcherPreview : v === "osd" ? osdPreview : gallery;
          target.grabToImage((r) => {
            const path = root.snapshotDir + "/" + v + "-" + mode + ".png";
            console.log("datum: snapshot " + path + " " + r.saveToFile(path));
            queue = queue.slice(1);
            shot.restart();
          });
        }
      }
    }
  }
}
