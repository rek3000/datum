import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Idle and sleep policy. Replaces hypridle, so no extra package is needed.
//   4:30 dim   5:00 lock   5:30 screens off   (no idle suspend by default)
// Settings > Power changes each time (settings.json power.*, 0 = never).
// Idle inhibitors (video playback, presentation apps) pause all of it.
// Before any suspend (lid, idle, menu) logind waits on our delay inhibitor
// until the lock surface is up, so the screen never shows unlocked on resume.
Scope {
  id: root
  required property var lockCtx
  readonly property bool active: Compositor.isHyprland

  property bool dimmed: dimMon.isIdle && !lockCtx.locked

  readonly property int tDim: Settings.value("power.dim")
  readonly property int tLock: Settings.value("power.lock")
  readonly property int tOff: Settings.value("power.off")
  readonly property int tSuspend: Settings.value("power.suspend")
  IdleMonitor { id: dimMon;  enabled: root.active && root.tDim > 0; timeout: Math.max(1, root.tDim); respectInhibitors: true }
  IdleMonitor {
    enabled: root.active && root.tLock > 0; timeout: Math.max(1, root.tLock); respectInhibitors: true
    onIsIdleChanged: if (isIdle) root.lockCtx.lock()
  }
  IdleMonitor {
    enabled: root.active && root.tOff > 0; timeout: Math.max(1, root.tOff); respectInhibitors: true
    onIsIdleChanged: Compositor.dpms(!isIdle)
  }
  IdleMonitor {
    enabled: root.active && root.tSuspend > 0; timeout: Math.max(1, root.tSuspend); respectInhibitors: true
    onIsIdleChanged: if (isIdle) suspend.running = true
  }
  Process { id: suspend; command: ["systemctl", "suspend"] }

  // Delay inhibitor: held while awake, released once locked before sleep.
  Process {
    id: inhibitor
    running: root.active
    // tail --pid exits with the shell, so a crashed shell never leaks the inhibitor.
    command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=DATUM",
              "--why=Lock the screen before sleep",
              "tail", "--pid=" + Quickshell.processId, "-f", "/dev/null"]
  }

  // logind signals: PrepareForSleep(true/false), and Lock from `loginctl lock-session`.
  Process {
    running: root.active
    // setpriv ends the helper with the shell, even after a crash.
    command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
    stdout: SplitParser {
      onRead: (line) => {
        if (line.includes("PrepareForSleep (true")) {
          root.lockCtx.lock();
          root.sleeping = true;
        } else if (line.includes("PrepareForSleep (false")) {
          root.sleeping = false;
          inhibitor.running = true;
          Compositor.dpms(true);
        } else if (root.lockCtx.sessionPath !== "" && line.startsWith(root.lockCtx.sessionPath + ":")) {
          // loginctl lock-session / unlock-session for this session only
          if (line.includes("Session.Lock ()")) root.lockCtx.lock();
          else if (line.includes("Session.Unlock ()")) root.lockCtx.unlockExternal();
        }
      }
    }
  }
  // Let the system sleep when the compositor says that the lock covers every
  // screen. The long timer is for a lock that fails: logind waits 5 s at most.
  property bool sleeping: false
  Timer { interval: 100; running: root.sleeping && root.lockCtx.secure; onTriggered: inhibitor.running = false }
  Timer { interval: 4000; running: root.sleeping; onTriggered: inhibitor.running = false }

  // Dim overlay on every screen.
  Variants {
    model: root.active ? Quickshell.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-dim"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}          // click-through
      visible: root.dimmed || shade.opacity > 0
      color: "transparent"
      Rectangle {
        id: shade
        anchors.fill: parent
        color: "black"
        opacity: root.dimmed ? 0.55 : 0
        Behavior on opacity { NumberAnimation { duration: root.dimmed ? Theme.durDim : Theme.durClose } }
      }
    }
  }
}
