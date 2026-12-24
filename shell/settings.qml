//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "settings"
import "services"

// DATUM Settings: a separate Quickshell process (crash-isolated, no memory
// used while closed). Start with `datum settings [page]`.
// DATUM_SETTINGS_PAGE picks the first page.
ShellRoot {
  id: root
  // A display change that was not kept goes back before the window closes.
  function quit() {
    if (Displays.pendingConfirm) Displays.revert();
    Qt.callLater(Qt.quit);
  }
  SettingsWindow {
    id: win
    visible: true
    Component.onCompleted: { const p = Quickshell.env("DATUM_SETTINGS_PAGE"); if (p) open(p); }
    onCloseRequested: root.quit()
    onVisibleChanged: if (!visible) root.quit()
  }
  // `qs -p <shell>/settings.qml ipc call settings open <page>`: a second
  // `datum settings` reuses this window.
  IpcHandler {
    target: "settings"
    function open(page: string): void { win.open(page || "appearance"); }
    function close(): void { root.quit(); }
  }
}
