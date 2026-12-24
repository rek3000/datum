import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../theme"

// ext-session-lock: if this process dies while locked, the compositor keeps
// the session locked. Lock with `qs -c datum ipc call lock lock`.
Scope {
  id: root
  readonly property alias ctx: lockContext
  LockContext { id: lockContext }

  IpcHandler {
    target: "lock"
    function lock(): void { lockContext.lock(); }
    function isLocked(): bool { return lockContext.locked; }
  }

  WlSessionLock {
    id: sessionLock
    locked: lockContext.locked
    WlSessionLockSurface {
      id: surface
      color: Theme.paper
      readonly property bool primary: screen?.name === "HDMI-A-1" || Quickshell.screens.length === 1
      LockPoster {
        anchors.fill: parent
        ctx: lockContext   // distinct id: "ctx: ctx" resolved to the poster's own property
        primary: true
      }

      // Hidden text field owns keyboard input. A plain Keys handler on an
      // Item never got active focus inside the lock surface.
      TextInput {
        id: input
        width: 1; height: 1; opacity: 0
        focus: true
        echoMode: TextInput.Password
        enabled: !lockContext.busy
        text: lockContext.password
        onTextEdited: { lockContext.password = text; lockContext.failed = false; lockContext.status = ""; }
        onAccepted: lockContext.submit()
        Keys.onEscapePressed: { lockContext.password = ""; text = ""; }
        Component.onCompleted: forceActiveFocus()
      }
      Connections {
        target: lockContext
        function onPasswordChanged() { if (input.text !== lockContext.password) input.text = lockContext.password; }
      }
    }
  }
}
