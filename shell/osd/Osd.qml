import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "../theme"
import "../primitives"
import "../services"

// Volume and brightness OSD: tick ruler variant, lower center of the focused
// monitor. Volume shows on any change of the default output; brightness shows
// when the key binds call `qs -c datum ipc call osd brightness`.
Scope {
  id: root
  property string kind: "volume"      // "volume" | "brightness"
  property bool shown: false
  property bool armed: false          // ignore the initial values at startup

  readonly property int value: kind === "volume" ? Audio.volume : Brightness.percent
  readonly property bool muted: kind === "volume" && Audio.muted

  function show(k) { kind = k; shown = true; hide.restart(); }

  Timer { id: hide; interval: 1400; onTriggered: { root.shown = false; linger.restart(); } }
  Timer { id: linger; interval: 300 }   // keep the window for the fade-out
  Timer { interval: 2000; running: true; onTriggered: root.armed = true }

  Connections {
    target: Audio
    function onVolumeChanged() { if (root.armed && Audio.ready) root.show("volume"); }
    function onMutedChanged() { if (root.armed && Audio.ready) root.show("volume"); }
  }
  Connections {
    target: Brightness
    function onChanged() { if (root.armed && root.pendingBrightness) { root.pendingBrightness = false; root.show("brightness"); } }
  }
  property bool pendingBrightness: false

  IpcHandler {
    target: "osd"
    function brightness(): void { root.pendingBrightness = true; Brightness.refresh(); }
    function volume(): void { root.show("volume"); }
    // Super+B: next power profile (Saver, Balanced, Performance if the
    // hardware has it), then the OSD shows the three with the new one filled.
    function profile(): void {
      const order = [PowerProfile.PowerSaver, PowerProfile.Balanced].concat(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : []);
      PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length];
      root.show("profile");
    }
  }

  LazyLoader {
    active: root.shown || linger.running
    PanelWindow {
      screen: Quickshell.screens.find((s) => s.name === (Compositor.isHyprland ? Hyprland.focusedMonitor?.name : "")) ?? Quickshell.screens[0]
      anchors.bottom: true
      margins.bottom: Math.round((screen?.height ?? 1080) * 0.12)
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-osd"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      implicitWidth: 352
      implicitHeight: 105     // spare row, see Panel.qml
      color: "transparent"

      OsdBox {
        visible: root.kind !== "profile"
        width: parent.width; height: 104
        label: root.kind === "volume" ? (root.muted ? "Muted" : "Volume") : "Brightness"
        kind: root.kind
        value: root.value
        muted: root.muted
        opacity: root.shown ? 1 : 0
        Behavior on opacity { Ease { duration: root.shown ? Theme.durFast : Theme.durClose } }
      }
      // Power profile: three cells, the current one filled.
      Rectangle {
        visible: root.kind === "profile"
        width: parent.width; height: 104
        color: Theme.paperRaised; border.width: Theme.hairline; border.color: Theme.ink
        opacity: root.shown ? 1 : 0
        Behavior on opacity { Ease { duration: root.shown ? Theme.durFast : Theme.durClose } }
        Label { x: Theme.gapM; y: 12; text: "Power profile"; color: Theme.compute }
        Row {
          x: Theme.gapM; anchors.bottom: parent.bottom; anchors.bottomMargin: 16
          spacing: 4
          Repeater {
            model: [{ label: "Saver", value: PowerProfile.PowerSaver }, { label: "Balanced", value: PowerProfile.Balanced },
                    { label: "Performance", value: PowerProfile.Performance }].filter((p) => p.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            Cell {
              required property var modelData
              width: (352 - 2 * Theme.gapM - 8) / 3; height: 40
              interactive: false
              text: modelData.label
              kind: PowerProfiles.profile === modelData.value ? "inverse" : "outline"
            }
          }
        }
      }
    }
  }
}
