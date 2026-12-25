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
Grid {
  id: root
  property bool vertical: false
  columns: vertical ? 1 : 99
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
      implicitWidth: 28
      implicitHeight: 26
      // Fixed-size box: Cell sizes its content box from childrenRect, so
      // children must not anchor to that box (binding loop).
      Item {
        width: 18; height: 18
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
            // Icons become ink, two cases (docs/design-v3.md, tray):
            //   plate  most of the box is opaque (a logo on a colour square).
            //          The plate drops out; pixels count by how far their
            //          lightness is from the plate's, so the logo stays.
            //   glyph  a shape on transparency. Its alpha is the ink.
            const img = ctx.getImageData(0, 0, width, height), d = img.data;
            const ls = [];
            let x0 = width, y0 = height, x1 = -1, y1 = -1;
            for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 200) {
              ls.push((0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255);
              const x = (i / 4) % width, y = Math.floor(i / 4 / width);
              x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
            }
            // Opaque share of the icon's own box, so margins do not count.
            const plate = ls.length > 0.6 * (x1 - x0 + 1) * (y1 - y0 + 1);
            ls.sort((a, b) => a - b);
            const mid = ls.length ? ls[ls.length >> 1] : 0;
            let dev = 0;
            for (const l of ls) dev = Math.max(dev, Math.abs(l - mid));
            // One flat colour is a solid shape, not a plate.
            const plated = plate && dev > 0.15;
            // putImageData mangles alpha on the software backend, so the
            // result is drawn back one pixel at a time.
            const c = Theme.ink, w = width;
            ctx.clearRect(0, 0, width, height);
            for (let i = 0; i < d.length; i += 4) {
              if (d[i + 3] === 0) continue;
              let cover = d[i + 3] / 255;
              if (plated) {
                const l = (0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255;
                cover *= Math.min(1, Math.max(0, Math.abs(l - mid) / dev - 0.15) * 1.4);
              }
              if (cover < 0.04) continue;
              ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, cover);
              ctx.fillRect((i / 4) % w, Math.floor(i / 4 / w), 1, 1);
            }
          }
        }
        Rectangle {   // attention dot
          visible: cell.modelData.status === Status.NeedsAttention
          x: 16; y: -3; width: 4; height: 4; color: Theme.signal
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
