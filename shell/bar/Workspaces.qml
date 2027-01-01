import QtQuick
import Quickshell.Widgets
import "../theme"
import "../primitives"
import "../services"

// This screen's workspaces 1 to 9: cells in the top strip, blocks stacked in
// the left column. Beside the number are the icons of the apps there, one for
// each app, then "+2" when more do not fit. An empty one has a muted number.
Grid {
  id: root
  property var screen: null
  property bool vertical: false
  property bool tips: true
  readonly property var list: Compositor.workspacesOn(screen).map((w) => Object.assign(w, { apps: Compositor.appsOn(w.id) }))
  // Places for icons on each workspace. Fewer when many apps are open, so that
  // the strip stays clear of the title and the read-outs.
  readonly property int most: vertical ? 2 : [4, 3, 2].find((n) => list.reduce((sum, w) => sum + Math.min(n, w.apps.length), 0) <= 12) ?? 1
  columns: vertical ? 1 : 99
  spacing: 2
  Repeater {
    model: root.list.length             // a count: the cells stay when a window opens
    Cell {
      id: cell
      required property int index
      readonly property var ws: root.list[index] ?? ({ id: 0, label: "", active: false, urgent: false, windows: false, apps: [] })
      // "+2" takes the place of an icon, so it is never "+1".
      readonly property int shown: ws.apps.length <= root.most ? ws.apps.length : root.most - 1
      implicitWidth: root.vertical ? 50 : Math.max(30, items.width + 12)
      implicitHeight: root.vertical ? 30 : 26
      kind: ws.active ? "active" : ws.urgent ? "outline" : ws.windows ? "occupied" : "empty"
      line: kind === "outline" ? Theme.focusRing : 0
      tipBar: true
      tip: root.tips ? ws.apps.map((a) => a.count > 1 ? a.name + " (" + a.count + ")" : a.name).join(", ") : ""
      onClicked: Compositor.focusWorkspace(ws.id)
      onWheel: (w) => Compositor.cycleWorkspace(w.angleDelta.y < 0 ? 1 : -1)
      Row {
        id: items
        parent: cell; anchors.centerIn: parent
        spacing: root.vertical ? 2 : 4
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: root.vertical ? String(cell.ws.label) : String(cell.ws.label).padStart(2, "0")
          size: root.vertical ? Theme.sizeRow : Theme.sizeHint
          color: cell.textColor
        }
        Repeater {
          model: cell.shown
          Item {
            id: app
            required property int index
            readonly property var of: cell.ws.apps[index] ?? ({ name: "", icon: "" })
            width: 16; height: 16
            anchors.verticalCenter: parent?.verticalCenter
            // Not asynchronous: see the icon in LauncherPanel.qml.
            IconImage { anchors.fill: parent; visible: app.of.icon !== ""; source: app.of.icon; implicitSize: 16; mipmap: true }
            Box {
              anchors.fill: parent; visible: app.of.icon === ""
              color: "transparent"; line: Theme.hairline; stroke: cell.textColor
              Label { anchors.centerIn: parent; text: app.of.name.charAt(0).toUpperCase(); size: Theme.sizeCaption; color: cell.textColor }
            }
          }
        }
        Label {
          visible: cell.ws.apps.length > cell.shown
          anchors.verticalCenter: parent.verticalCenter
          text: "+" + (cell.ws.apps.length - cell.shown); size: Theme.sizeCaption; color: cell.textColor
        }
      }
    }
  }
}
