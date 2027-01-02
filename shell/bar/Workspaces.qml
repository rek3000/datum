import QtQuick
import Quickshell.Widgets
import "../theme"
import "../primitives"
import "../services"

// This screen's workspaces 1 to 9: cells in the top strip, blocks stacked in
// the left column. Beside the number are the icons of the apps there, one for
// each app, then "+2" when more do not fit. An empty one has a muted number.
//   click a number  go there          click an icon  focus that app
//   drag an icon    send the app to another workspace
Item {
  id: root
  property var screen: null
  property bool vertical: false
  property bool tips: true
  // compact: 20 px cells with the number and one dot per app, no icons. For
  // the ruler bar and the pills (Theme.barShape). Hover still lists the apps.
  property bool compact: false
  readonly property var list: Compositor.workspacesOn(screen).map((w) => Object.assign(w, { apps: Compositor.appsOn(w.id) }))
  // Places for icons on each workspace. Fewer when many apps are open, so that
  // the strip stays clear of the title and the read-outs.
  readonly property int most: compact ? 0 : vertical ? 2 : [4, 3, 2].find((n) => list.reduce((sum, w) => sum + Math.min(n, w.apps.length), 0) <= 12) ?? 1
  implicitWidth: grid.width; implicitHeight: grid.height

  // The app that the pointer carries, and the workspace under it.
  property var carried: null
  property Item over: null
  function carry(app, p) {
    carried = app;
    ghost.x = vertical ? (width - ghost.width) / 2 : p.x - ghost.width / 2;
    ghost.y = vertical ? p.y - ghost.height / 2 : (height - ghost.height) / 2;
    over = grid.childAt(Math.max(0, Math.min(width - 1, p.x)), Math.max(0, Math.min(height - 1, p.y)));
  }
  function drop(from) {
    const to = over?.ws?.id ?? 0;
    if (carried && to > 0 && to !== from) Compositor.sendWindows(carried.windows, to);
    carried = null; over = null;
  }

  component AppIcon: Item {
    property var of: null
    property color ink: Theme.ink
    width: 16; height: 16
    // Not asynchronous: see the icon in LauncherPanel.qml.
    IconImage { anchors.fill: parent; visible: source != ""; source: parent.of?.icon ?? ""; implicitSize: 16; mipmap: true }
    Box {
      anchors.fill: parent; visible: !parent.of?.icon
      color: Theme.well
      Label { anchors.centerIn: parent; text: (parent.parent.of?.name ?? "").charAt(0).toUpperCase(); size: Theme.sizeCaption; color: parent.parent.ink }
    }
  }

  Grid {
    id: grid
    columns: root.vertical ? 1 : 99
    spacing: 2
    Repeater {
      model: root.list.length             // a count: the cells stay when a window opens
      Cell {
        id: cell
        required property int index
        readonly property var ws: root.list[index] ?? ({ id: 0, label: "", active: false, urgent: false, windows: false, apps: [] })
        readonly property bool target: root.carried !== null && root.over === cell
        // "+2" takes the place of an icon, so it is never "+1".
        readonly property int shown: root.compact ? 0 : ws.apps.length <= root.most ? ws.apps.length : root.most - 1
        implicitWidth: root.compact ? Math.max(22, items.width + 10) : root.vertical ? 50 : Math.max(30, items.width + 12)
        implicitHeight: root.compact ? 18 : root.vertical ? 32 : 30
        radius: root.compact && !Theme.barRuler ? height / 2 : 0
        kind: ws.active ? (root.compact ? "inverse" : "on") : ws.urgent ? "active" : ws.windows ? "occupied" : "empty"
        line: target ? Theme.focusRing : 0
        tipBar: true; litSide: root.vertical && !root.compact
        tip: root.tips && !root.carried ? ws.apps.map((a) => a.windows.length > 1 ? a.name + " (" + a.windows.length + ")" : a.name).join(", ") : ""
        onClicked: Compositor.focusWorkspace(ws.id)
        onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
        Row {
          id: items
          parent: cell; z: 1; anchors.centerIn: parent
          spacing: root.vertical ? 2 : 4
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.vertical ? String(cell.ws.label) : String(cell.ws.label)
            size: root.compact ? Theme.sizeLabel : root.vertical ? Theme.sizeRow : Theme.sizeHint
            color: cell.textColor; strong: cell.ws.active
          }
          Row {
            visible: root.compact
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            Repeater { model: Math.min(3, cell.ws.apps.length); Rectangle { required property int index; width: 3; height: 3; radius: 2; color: cell.textColor; opacity: index === 2 && cell.ws.apps.length > 3 ? 0.5 : 1 } }
          }
          Repeater {
            visible: !root.compact
            model: cell.shown
            AppIcon {
              id: app
              required property int index
              of: cell.ws.apps[index] ?? null
              ink: cell.textColor
              anchors.verticalCenter: parent?.verticalCenter
              opacity: root.carried && grab.held ? 0.3 : 1
              // No hoverEnabled: the cell below keeps the hover and its tip.
              MouseArea {
                id: grab
                property bool held: false
                property point start
                anchors.fill: parent; anchors.margins: -2
                cursorShape: Qt.PointingHandCursor
                preventStealing: true
                onPressed: (e) => { Tips.dismiss(); start = Qt.point(e.x, e.y); }
                onPositionChanged: (e) => {
                  if (!held && Math.hypot(e.x - start.x, e.y - start.y) < 6) return;
                  if (!held) root.carried = app.of;
                  held = true;
                  root.carry(root.carried, mapToItem(root, e.x, e.y));
                }
                onReleased: { if (held) root.drop(cell.ws.id); else if (app.of) Compositor.focusNext(app.of.windows); held = false; }
                enabled: !root.compact
                onCanceled: { held = false; root.carried = null; root.over = null; }
                Component.onDestruction: if (held) { root.carried = null; root.over = null; }
              }
            }
          }
          Label {
            visible: !root.compact && cell.ws.apps.length > cell.shown
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + (cell.ws.apps.length - cell.shown); size: Theme.sizeCaption; color: cell.textColor
          }
        }
      }
    }
  }

  AppIcon { id: ghost; z: 2; visible: root.carried !== null; of: root.carried; width: 22; height: 22 }
}
