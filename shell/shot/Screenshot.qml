import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../primitives"
import "../services"

// Screenshots without extra packages: Quickshell's ScreencopyView freezes the
// screen, you drag a rectangle, and the crop is saved to
// ~/Pictures/Screenshots and copied to the clipboard.
//
// Runs as its own short-lived process (screenshot.qml), started by the main
// shell's `screenshot` IPC. Inside the main shell the capture never starts
// under the software renderer once other layer windows exist; a fresh
// process captures reliably and keeps the GPU path out of the main shell.
Scope {
  id: root
  property string mode: ""                 // "" | "region" | "screen"
  readonly property string dir: (Quickshell.env("XDG_PICTURES_DIR") || Quickshell.env("HOME") + "/Pictures") + "/Screenshots"
  readonly property var focusedScreen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]

  signal done()
  onModeChanged: if (mode === "") done()

  function fileName() { return root.dir + "/Screenshot_" + Qt.formatDateTime(new Date(), "yyyyMMdd_HHmmss") + ".png"; }
  // Save, copy, tell the user. Runs after the overlay is gone.
  function save(grab) {
    const path = fileName();
    Quickshell.execDetached(["mkdir", "-p", root.dir]);
    if (!grab.saveToFile(path)) { Quickshell.execDetached(["notify-send", "-a", "Screenshot", "Screenshot failed", "Could not write " + path]); return; }
    Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
    Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-i", path, "Screenshot saved", path.replace(Quickshell.env("HOME"), "~") + " · copied"]);
  }

  // One overlay per screen in region mode (you can drag on any screen);
  // only the focused screen in screen mode.
  Variants {
    model: root.mode === "" ? [] : root.mode === "region" ? Quickshell.screens : [root.focusedScreen]
    PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-screenshot"
      WlrLayershell.keyboardFocus: root.mode === "region" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      color: "transparent"

      // Frozen copy of this screen, taken before anything is drawn on top.
      Item {
        id: shot
        anchors.fill: parent
        ScreencopyView {
          id: view
          anchors.fill: parent
          captureSource: win.modelData
          // Live until the first frame arrives, then frozen.
          live: !hasContent
          onHasContentChanged: if (hasContent && root.mode === "screen") Qt.callLater(() => win.capture(0, 0, width, height))
        }
      }

      // Crop by grabbing an item the size of the selection that shows the
      // frozen copy at an offset. Rendered at the screen's pixel scale.
      Item {
        id: crop
        visible: false
        clip: true
        property real sx: 0; property real sy: 0
        ShaderEffectSource { x: -crop.sx; y: -crop.sy; width: shot.width; height: shot.height; sourceItem: shot; live: false }
      }
      function capture(x, y, w, h) {
        crop.sx = x; crop.sy = y; crop.width = w; crop.height = h;
        const k = win.modelData.devicePixelRatio || 1;
        crop.visible = true;
        crop.grabToImage((r) => { root.save(r); root.mode = ""; }, Qt.size(Math.round(w * k), Math.round(h * k)));
      }

      // ---- region selection (region mode only) ----
      Item {
        anchors.fill: parent
        visible: root.mode === "region"
        focus: true
        Keys.onEscapePressed: root.mode = ""
        // Enter with no selection takes the whole screen.
        Keys.onReturnPressed: sel.w > 0 ? win.capture(sel.x, sel.y, sel.w, sel.h) : win.capture(0, 0, width, height)

        QtObject { id: sel; property real x0; property real y0; property real x; property real y; property real w; property real h }

        // Dim everything outside the selection.
        Rectangle { x: 0; y: 0; width: parent.width; height: sel.y; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: 0; y: sel.y + sel.h; width: parent.width; height: parent.height - sel.y - sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: 0; y: sel.y; width: sel.x; height: sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle { x: sel.x + sel.w; y: sel.y; width: parent.width - sel.x - sel.w; height: sel.h; color: Qt.alpha(Theme.paper, 0.55) }
        Rectangle {
          x: sel.x - 1; y: sel.y - 1; width: sel.w + 2; height: sel.h + 2
          visible: sel.w > 0
          color: "transparent"; border.width: 1; border.color: Theme.signal
        }
        // Size readout, pixel units, under the selection.
        Rectangle {
          visible: sel.w > 0
          x: sel.x; y: Math.min(parent.height - 22, sel.y + sel.h + 6)
          width: dims.implicitWidth + 12; height: 18
          color: Theme.ink
          Label { id: dims; anchors.centerIn: parent; tone: "paper"; size: Theme.sizeCaption
                  text: Math.round(sel.w * (win.modelData.devicePixelRatio || 1)) + " × " + Math.round(sel.h * (win.modelData.devicePixelRatio || 1)) }
        }
        // Legend while nothing is selected.
        Rectangle {
          visible: sel.w === 0
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height * 0.12
          width: legend.implicitWidth + 24; height: 30
          color: Theme.paperRaised; border.width: 1; border.color: Theme.ink
          KeyLegend { id: legend; anchors.centerIn: parent; pairs: [["Select", "Drag"], ["Whole screen", "↵"], ["Cancel", "Esc"]] }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.CrossCursor
          onPressed: (m) => { sel.x0 = m.x; sel.y0 = m.y; sel.x = m.x; sel.y = m.y; sel.w = 0; sel.h = 0; }
          onPositionChanged: (m) => {
            sel.x = Math.min(sel.x0, m.x); sel.y = Math.min(sel.y0, m.y);
            sel.w = Math.abs(m.x - sel.x0); sel.h = Math.abs(m.y - sel.y0);
          }
          onReleased: if (sel.w > 3 && sel.h > 3) win.capture(sel.x, sel.y, sel.w, sel.h)
        }
      }
    }
  }
}
