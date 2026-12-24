import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.SystemTray
import "../theme"
import "../primitives"

// StatusNotifier tray. Using SystemTray makes this shell the tray watcher.
// Left click activates, right click (or a menu-only item) opens the app menu.
// Menus are drawn by TrayMenu.qml in DATUM style.
Row {
  id: root
  spacing: 2
  TrayMenu { id: trayMenu; anchor.window: QsWindow.window }

  // Scriptable: `qs -c datum ipc call tray list`, `... tray menu <id>`.
  IpcHandler {
    target: "tray"
    enabled: root.visible
    function list(): string { return SystemTray.items.values.map((i) => i.id).join("\n"); }
    function menu(id: string): void {
      const i = SystemTray.items.values.findIndex((x) => x.id === id);
      if (i >= 0 && SystemTray.items.values[i].hasMenu) trayMenu.openFor(SystemTray.items.values[i], rep.itemAt(i));
    }
    function close(): void { trayMenu.close(); }
  }
  Repeater {
    id: rep
    model: SystemTray.items
    Cell {
      id: cell
      required property var modelData
      implicitWidth: 22
      // Fixed-size box: Cell sizes its content box from childrenRect, so
      // children must not anchor to that box (binding loop).
      Item {
        width: 14; height: 14
        // App icons are drawn as ink silhouettes (design v3): the shape stays
        // recognisable, the colour goes. Canvas does the masking because the
        // shell runs on the software renderer, which has no shader effects.
        Canvas {
          id: ink
          anchors.fill: parent
          readonly property string src: String(cell.modelData.icon)
          onSrcChanged: { if (src) loadImage(src); requestPaint(); }
          Component.onCompleted: if (src) loadImage(src)
          onImageLoaded: requestPaint()
          Connections { target: Theme; function onInkChanged() { ink.requestPaint(); } }
          onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!src || !isImageLoaded(src)) return;
            ctx.drawImage(src, 0, 0, width, height);
            // Map each pixel's lightness to ink coverage, stretched to the
            // icon's own range. Light mode: darker pixels get more ink; dark
            // mode the other way. A white logo on a colour square stays a
            // logo instead of becoming a solid block.
            const img = ctx.getImageData(0, 0, width, height), d = img.data;
            const dark = Theme.themeName === "dark";
            let lo = 1, hi = 0;
            for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 40) {
              const l = (0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255;
              lo = Math.min(lo, l); hi = Math.max(hi, l);
            }
            // putImageData mangles alpha on the software backend, so the
            // result is drawn back one pixel at a time.
            const span = Math.max(0.2, hi - lo), c = Theme.ink, w = width;
            ctx.clearRect(0, 0, width, height);
            for (let i = 0; i < d.length; i += 4) {
              if (d[i + 3] === 0) continue;
              const l = ((0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255 - lo) / span;
              const cover = Math.max(0, Math.min(1, 0.15 + 0.85 * (dark ? l : 1 - l)));
              ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, cover * d[i + 3] / 255);
              ctx.fillRect((i / 4) % w, Math.floor(i / 4 / w), 1, 1);
            }
          }
        }
        Rectangle {   // attention dot
          visible: cell.modelData.status === Status.NeedsAttention
          x: 12; y: -3; width: 4; height: 4; color: Theme.signal
        }
      }
      onClicked: (m) => {
        const item = cell.modelData;
        if (m.button === Qt.LeftButton && !item.onlyMenu) item.activate();
        else if (m.button === Qt.MiddleButton) item.secondaryActivate();
        else if (item.hasMenu) trayMenu.openFor(item, cell);
      }
    }
  }
}
