pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default output device (PipeWire). Volume 0..100 (can exceed 100 if boosted).
Singleton {
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property bool ready: sink?.ready ?? false
  readonly property int volume: Math.round((sink?.audio?.volume ?? 0) * 100)
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property string name: sink?.description || sink?.nickname || sink?.name || ""

  // Bind the node so its audio properties stay live.
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
}
