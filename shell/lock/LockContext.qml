import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Lock state and PAM. One instance, shared by the lock surfaces on every screen.
// A flag file in XDG_RUNTIME_DIR survives a shell crash, so a restarted shell
// locks again at once (Hyprland keeps the session locked meanwhile, and
// misc.allow_session_lock_restore lets the new shell take over).
Scope {
  id: root
  property bool locked: false
  property bool secure: false         // the lock covers every screen now (Lock.qml)
  property string password: ""
  property bool busy: pam.active
  property string status: ""        // shown under the password row
  property bool failed: false
  signal unlocked()

  // logind session object of this shell, e.g. /org/freedesktop/login1/session/c1.
  // Used to match Lock/Unlock signals and to publish LockedHint.
  property string sessionPath: ""

  readonly property string flagPath: (Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp") + "/datum-locked"

  function lock() {
    if (locked) return;
    password = ""; status = ""; failed = false;
    locked = true;
    flag.setText("1\n");
  }
  // `loginctl unlock-session`: logind already authorized the caller (polkit).
  function unlockExternal() {
    if (!locked) return;
    pam.abort();
    finishUnlock();
  }
  function finishUnlock() {
    locked = false; password = ""; status = ""; failed = false;
    flag.setText("0\n");
    unlocked();
  }
  onLockedChanged: if (sessionPath !== "") hint.exec(["busctl", "--system", "call", "org.freedesktop.login1",
    sessionPath, "org.freedesktop.login1.Session", "SetLockedHint", "b", locked ? "true" : "false"])

  Process {
    running: true
    command: ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
              "org.freedesktop.login1.Manager", "GetSessionByPID", "u", String(Quickshell.processId)]
    stdout: StdioCollector { onStreamFinished: root.sessionPath = (text.match(/"([^"]+)"/) ?? [])[1] ?? "" }
  }
  Process { id: hint }

  function submit() {
    if (busy || password === "") return;
    status = "Checking"; failed = false;
    pam.start();
  }

  FileView {
    id: flag
    path: root.flagPath
    printErrors: false
    // Restore after a crash: the file exists only while locked.
    Component.onCompleted: if (flag.text().trim() === "1") root.locked = true
    blockLoading: true
  }

  PamContext {
    id: pam
    config: "login"
    onResponseRequiredChanged: {
      if (!responseRequired) return;
      respond(root.password);
    }
    onCompleted: (result) => {
      if (result === PamResult.Success) {
        root.finishUnlock();
      } else {
        root.password = ""; root.failed = true;
        root.status = result === PamResult.MaxTries ? "Too many attempts. Wait, then try again" : "Wrong password";
      }
    }
    onError: (err) => { root.password = ""; root.failed = true; root.status = "PAM error: " + PamError.toString(err); }
  }
}
