pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// PipeWire audio. Volume 0..100: a boost above 100% is pulled back down,
// because the speaker is not louder past it, only clipped.
Singleton {
  id: root
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool ready: sink?.ready ?? false
  readonly property int volume: Math.min(100, Math.round((sink?.audio?.volume ?? 0) * 100))
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property string name: nodeName(sink)

  // Hardware outputs, and apps that are playing (output streams).
  readonly property var sinks: Pipewire.nodes.values.filter((n) => n.isSink && !n.isStream && n.audio)
  // Quickshell marks app playback streams as isSink (they feed a sink).
  readonly property var sources: Pipewire.nodes.values.filter((n) => !n.isSink && !n.isStream && n.audio && !(n.name ?? "").endsWith(".monitor"))
  readonly property var streams: Pipewire.nodes.values.filter((n) => n.isStream && n.isSink && n.audio)

  // The same by app, [{ name, nodes }]: an app can play more than one sound.
  readonly property var apps: {
    const by = {};
    for (const n of streams) {
      const name = nodeName(n);
      if (!by[name]) by[name] = { name, nodes: [] };
      by[name].nodes.push(n);
    }
    return Object.values(by);
  }

  function nodeName(n) {
    if (!n) return "";
    if (n.isStream) return n.properties["application.name"] || n.name || "";
    return n.description || n.nickname || n.name || "";
  }
  function setVolume(n, v) { if (n?.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(1, v / 100)); } }
  function nudge(n, d) { if (n?.audio) setVolume(n, Math.round(n.audio.volume * 100) + d); }
  function toggleMute(n) { if (n?.audio) n.audio.muted = !n.audio.muted; }
  // All sounds of an app follow the first one.
  function toggleAll(nodes) { const m = !(nodes[0]?.audio?.muted ?? false); for (const n of nodes) if (n?.audio) n.audio.muted = m; }
  function setDefault(n) { Pipewire.preferredDefaultAudioSink = n; }
  function setDefaultSource(n) { Pipewire.preferredDefaultAudioSource = n; }

  // Anything above 100% (a boost set elsewhere) comes back to 100 at once.
  Connections {
    target: root.sink?.audio ?? null
    function onVolumesChanged() { if (target.volume > 1) target.volume = 1; }
  }

  // Bind nodes so their audio properties stay live. App streams are bound only
  // where they show (AudioPanel, SoundPage): binding a short sound that has
  // already ended makes Quickshell drop and reopen its PipeWire connection.
  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(root.sinks).concat(root.sources) }
}
