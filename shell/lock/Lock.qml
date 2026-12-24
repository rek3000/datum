import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../theme"

// ext-session-lock: if this process dies while locked, the compositor keeps
// the session locked. Lock with `qs -c datum ipc call lock lock`.
Scope {
  id: root
  readonly property alias ctx: ctx
  LockContext { id: ctx }

  IpcHandler {
    target: "lock"
    function lock(): void { ctx.lock(); }
    function isLocked(): bool { return ctx.locked; }
  }

  WlSessionLock {
    id: sessionLock
    locked: ctx.locked
    WlSessionLockSurface {
      id: surface
      color: Theme.paper
      readonly property bool primary: screen?.name === "HDMI-A-1" || Quickshell.screens.length === 1
      LockPoster {
        anchors.fill: parent
        ctx: ctx
        primary: true
      }

      // Hidden text field owns keyboard input. A plain Keys handler on an
      // Item never got active focus inside the lock surface.
      TextInput {
        id: input
        width: 1; height: 1; opacity: 0
        focus: true
        echoMode: TextInput.Password
        enabled: !ctx.busy
        text: ctx.password
        onTextEdited: { ctx.password = text; ctx.failed = false; ctx.status = ""; }
        onAccepted: ctx.submit()
        Keys.onEscapePressed: { ctx.password = ""; text = ""; }
        Component.onCompleted: forceActiveFocus()
      }
      Connections {
        target: ctx
        function onPasswordChanged() { if (input.text !== ctx.password) input.text = ctx.password; }
      }
    }
  }
}
