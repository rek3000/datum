pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// PipeWire audio. Volume 0..100 (can exceed 100 if boosted).
Singleton {
  id: root
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool ready: sink?.ready ?? false
  readonly property int volume: Math.round((sink?.audio?.volume ?? 0) * 100)
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property string name: nodeName(sink)

  // Hardware outputs, and apps that are playing (output streams).
  readonly property var sinks: Pipewire.nodes.values.filter((n) => n.isSink && !n.isStream && n.audio)
  // Quickshell marks app playback streams as isSink (they feed a sink).
  readonly property var sources: Pipewire.nodes.values.filter((n) => !n.isSink && !n.isStream && n.audio && !(n.name ?? "").endsWith(".monitor"))
  readonly property var streams: Pipewire.nodes.values.filter((n) => n.isStream && n.isSink && n.audio)

  function nodeName(n) {
    if (!n) return "";
    if (n.isStream) return n.properties["application.name"] || n.name || "";
    return n.description || n.nickname || n.name || "";
  }
  function setVolume(n, v) { if (n?.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(1.5, v / 100)); } }
  function nudge(n, d) { if (n?.audio) setVolume(n, Math.round(n.audio.volume * 100) + d); }
  function toggleMute(n) { if (n?.audio) n.audio.muted = !n.audio.muted; }
  function setDefault(n) { Pipewire.preferredDefaultAudioSink = n; }
  function setDefaultSource(n) { Pipewire.preferredDefaultAudioSource = n; }

  // Bind nodes so their audio properties stay live. App streams are bound only
  // where they show (AudioPanel, SoundPage): binding a short sound that has
  // already ended makes Quickshell drop and reopen its PipeWire connection.
  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(root.sinks).concat(root.sources) }
}
