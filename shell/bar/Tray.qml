import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../theme"
import "../primitives"

// StatusNotifier tray. Using SystemTray makes this shell the tray watcher.
// Left click activates, right click (or a menu-only item) opens the app menu.
// v1 uses the app's own menu; the DATUM MenuList version comes in M2.
Row {
  id: root
  spacing: 2
  Repeater {
    model: SystemTray.items
    Cell {
      id: cell
      required property var modelData
      implicitWidth: 22
      IconImage {
        source: cell.modelData.icon
        implicitSize: 14
      }
      Rectangle {   // attention dot
        visible: cell.modelData.status === Status.NeedsAttention
        width: 4; height: 4; color: Theme.signal
        anchors { top: parent.top; right: parent.right; margins: 2 }
      }
      onClicked: (m) => {
        const item = cell.modelData;
        if (m.button === Qt.LeftButton && !item.onlyMenu) item.activate();
        else if (m.button === Qt.MiddleButton) item.secondaryActivate();
        else if (item.hasMenu) {
          const p = cell.mapToItem(null, 0, cell.height + 4);
          item.display(QsWindow.window, p.x, p.y);
        }
      }
    }
  }
}
