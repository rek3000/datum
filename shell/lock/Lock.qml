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
        focus: true
        Keys.onPressed: (e) => {
          if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) ctx.submit();
          else if (e.key === Qt.Key_Escape) ctx.password = "";
          else if (e.key === Qt.Key_Backspace) ctx.password = ctx.password.slice(0, -1);
          else if (e.text && e.text.length === 1 && e.text >= " " && !ctx.busy) { ctx.password += e.text; ctx.failed = false; ctx.status = ""; }
          e.accepted = true;
        }
      }
    }
  }
}
