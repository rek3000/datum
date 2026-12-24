import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import ".."

// A page that is planned but not built. Says which phase brings it and, when
// a shell panel covers it today, opens that panel.
Page {
  id: root
  SettingRow {
    label: "Not built yet"
    hint: "Planned for phase " + (root.page.phase ?? "") + ". See docs/settings-app.md."
    value: "PHASE " + (root.page.phase ?? "")
    Button {
      visible: !!root.page.panel
      text: "OPEN " + (root.page.panel ?? "").toUpperCase() + " PANEL"
      onClicked: Quickshell.execDetached(["qs", "-c", "datum", "ipc", "call", "panel", "toggle", root.page.panel])
    }
  }
}
