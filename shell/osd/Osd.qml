import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "../theme"
import "../primitives"
import "../services"

// Volume and brightness OSD: lower center of the focused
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
    function onVolumeChanged() { Qt.callLater(root.checkVolume); }
    function onMutedChanged() { Qt.callLater(root.checkVolume); }
    function onSinkChanged() { settle.restart(); }
    function onReadyChanged() { settle.restart(); }
  }
  // Show only a value that differs from the last one. A new output, or the same
  // one after PipeWire reconnects, first reports 0 and 100: wait until it settles.
  property string seen: ""
  function checkVolume() {
    if (settle.running || !Audio.ready) return;
    const now = Audio.volume + (Audio.muted ? " muted" : "");
    if (now === seen) return;
    if (armed && seen !== "") show("volume");
    seen = now;
  }
  Timer { id: settle; interval: 300; running: true; onTriggered: root.checkVolume() }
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
      // Above the desktop display while it shows there; otherwise lower center.
      readonly property bool onPrimary: Screens.isPrimary(screen)
      margins.bottom: Math.max(Math.round((screen?.height ?? 1080) * 0.12), onPrimary ? Layout.desktopBand + Theme.gapS : 0)
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-osd"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      implicitWidth: 353
      implicitHeight: 105     // spare column and row, see Panel.qml
      color: "transparent"

      OsdBox {
        visible: root.kind !== "profile"
        width: 352; height: 104
        label: root.kind === "volume" ? (root.muted ? "Muted" : "Volume") : "Brightness"
        kind: root.kind
        value: root.value
        muted: root.muted
        opacity: root.shown ? 1 : 0
        Behavior on opacity { Ease { duration: root.shown ? Theme.durFast : Theme.durClose } }
      }
      // Power profile: three cells, the current one lit.
      Box {
        visible: root.kind === "profile"
        width: 352; height: 104
        color: Theme.paperRaised; line: Theme.hairline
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
              kind: PowerProfiles.profile === modelData.value ? "on" : "empty"
            }
          }
        }
      }
    }
  }
}
