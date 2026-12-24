pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Io

// Now playing (MPRIS) plus the output level history that drives the barcode.
Singleton {
  id: root
  // Private browsing is never shown. A player is skipped when its app has a
  // private or incognito window open, or when it reports Gecko's private
  // fallback metadata (no artist, title is the browser name).
  property var privatePids: []         // PIDs that own a private window
  property var playerPids: ({})        // dbusName -> PID
  function isPrivate(p) {
    if (privatePids.includes(playerPids[p.dbusName])) return true;
    const t = (p.trackTitle ?? "").trim();
    return (p.trackArtist ?? "") === "" && (t === p.identity || /^(zen|firefox|mozilla firefox|librewolf|zen browser)$/i.test(t));
  }
  readonly property var players: Mpris.players.values.filter((p) => !isPrivate(p))
  // Prefer the player that is playing; else the first one.
  readonly property var player: players.find((p) => p.isPlaying) ?? players[0] ?? null
  readonly property bool present: player !== null && (player.trackTitle ?? "") !== ""
  readonly property bool playing: player?.isPlaying ?? false
  readonly property string title: player?.trackTitle ?? ""
  readonly property string artist: player?.trackArtist ?? ""
  property real position: 0
  readonly property real length: player?.length ?? 0

  function fmt(s) { s = Math.max(0, Math.floor(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
  function toggle() { player?.togglePlaying(); }
  function next() { player?.next(); }
  function previous() { player?.previous(); }

  property bool active: false          // the widget sets this while visible

  // Output level history, newest last, 0..1. Real data: what is playing now.
  readonly property int historySize: 72
  property var levels: new Array(historySize).fill(0)

  readonly property var privateTitle: /Private Browsing|Incognito|\(Private\)/i

  // Map each player's bus name to its PID once.
  Variants {
    model: Mpris.players.values
    delegate: Process {
      required property var modelData
      running: true
      command: ["busctl", "--user", "call", "org.freedesktop.DBus", "/org/freedesktop/DBus",
                "org.freedesktop.DBus", "GetConnectionUnixProcessID", "s", modelData.dbusName]
      stdout: StdioCollector {
        onStreamFinished: {
          const pid = parseInt(text.split(" ")[1]);
          if (!isNaN(pid)) { const m = Object.assign({}, root.playerPids); m[modelData.dbusName] = pid; root.playerPids = m; }
        }
      }
    }
  }

  // Windows change titles often; poll the client list while players exist.
  Process {
    id: clients
    command: ["hyprctl", "-j", "clients"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.privatePids = JSON.parse(text).filter((c) => root.privateTitle.test(c.title)).map((c) => c.pid);
        } catch (e) {}
      }
    }
  }
  Timer {
    interval: 2000; repeat: true; triggeredOnStart: true
    running: Mpris.players.values.length > 0
    onTriggered: clients.running = true
  }

  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
  PwNodePeakMonitor { id: peak; node: Pipewire.defaultAudioSink; enabled: root.active && root.playing }

  Timer {
    interval: 50; repeat: true
    running: root.active && root.present
    onTriggered: {
      root.position = root.player?.position ?? 0;
      const v = root.playing ? Math.min(1, Math.sqrt(peak.peak)) : 0;
      root.levels = root.levels.slice(1).concat([v]);
    }
  }
}
