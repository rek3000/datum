import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Idle and sleep policy. Replaces hypridle, so no extra package is needed.
//   4:30 dim   5:00 lock   5:30 screens off   20:00 suspend
// Idle inhibitors (video playback, presentation apps) pause all of it.
// Before any suspend (lid, idle, menu) logind waits on our delay inhibitor
// until the lock surface is up, so the screen never shows unlocked on resume.
Scope {
  id: root
  required property var lockCtx
  readonly property bool active: Compositor.isHyprland

  property bool dimmed: dimMon.isIdle && !lockCtx.locked

  IdleMonitor { id: dimMon;  enabled: root.active; timeout: 270; respectInhibitors: true }
  IdleMonitor {
    enabled: root.active; timeout: 300; respectInhibitors: true
    onIsIdleChanged: if (isIdle) root.lockCtx.lock()
  }
  IdleMonitor {
    enabled: root.active; timeout: 330; respectInhibitors: true
    onIsIdleChanged: Compositor.dpms(!isIdle)
  }
  IdleMonitor {
    enabled: root.active; timeout: 1200; respectInhibitors: true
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
    command: ["sh", "-c", "gdbus monitor --system --dest org.freedesktop.login1 & m=$!; tail --pid=" + Quickshell.processId + " -f /dev/null; kill $m"]
    stdout: SplitParser {
      onRead: (line) => {
        if (line.includes("PrepareForSleep (true")) {
          root.lockCtx.lock();
          release.restart();
        } else if (line.includes("PrepareForSleep (false")) {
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
  // Give the lock surface a few frames to render, then let the system sleep.
  Timer { id: release; interval: 400; onTriggered: inhibitor.running = false }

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
