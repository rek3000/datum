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
  property bool tips: true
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
      implicitWidth: vertical ? 28 : Theme.barRuler ? 24 : 28
      implicitHeight: vertical || !Theme.barRuler ? 26 : 20
      tipBar: true; tip: root.tips && !trayMenu.visible ? cell.modelData.tooltipTitle || cell.modelData.title || cell.modelData.id : ""
      // Fixed-size box: Cell sizes its content box from childrenRect, so
      // children must not anchor to that box (binding loop).
      Item {
        width: Theme.barRuler && !vertical ? 14 : 18; height: width
        // App icons keep their own colours (user choice: ink silhouettes
        // lost detail and read poorly at 18 px).
        // Not asynchronous: see the icon in LauncherPanel.qml.
        IconImage {
          anchors.fill: parent
          source: cell.modelData.icon
          implicitSize: 18
          mipmap: true
        }
        Rectangle {   // attention dot
          visible: cell.modelData.status === Status.NeedsAttention
          x: parent.width - 2; y: -3; width: 4; height: 4; color: Theme.signal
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
