pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Io

// Now playing (MPRIS) plus the output level history that drives the barcode.
Singleton {
  id: root
  // Private browsing is never shown.
  // - Firefox-family browsers (Zen, Firefox, LibreWolf) already hide a private
  //   tab's metadata: MPRIS then reports no artist and the browser name as the
  //   title ("Zen", "Firefox is playing media"). Those players are skipped,
  //   so a normal tab still shows while a private window is open.
  // - Chromium-family browsers report incognito metadata as normal, so their
  //   player is skipped while the browser has an incognito window open.
  readonly property var geckoFallback: /^(zen|zen browser|firefox|mozilla firefox|librewolf|floorp|waterfox)( is playing media)?$/i
  readonly property var chromium: /chrom|brave|vivaldi|thorium|opera|edge/i
  property var playerPids: ({})        // dbusName -> PID
  function isPrivate(p) {
    const t = (p.trackTitle ?? "").trim();
    if ((p.trackArtist ?? "") === "" && (t === "" || t === p.identity || geckoFallback.test(t))) return true;
    if (chromium.test((p.identity ?? "") + " " + (p.desktopEntry ?? "")) && Compositor.privatePids.includes(playerPids[p.dbusName])) return true;
    return false;
  }
  readonly property var players: Mpris.players.values.filter((p) => !isPrivate(p))
  // The player that plays. After a pause it stays, until another one plays.
  property var last: null
  readonly property var player: players.find((p) => p.isPlaying) ?? players.find((p) => p === last) ?? players[0] ?? null
  onPlayerChanged: Qt.callLater(() => { if (playing) last = player; })
  // For the bar: while it plays, and for 10 minutes after.
  readonly property bool recent: present && (playing || linger.running)
  Timer { id: linger; interval: 600000 }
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

  // `qs -c datum ipc call media status`: players and whether each is hidden.
  // Prints no titles, so it is safe to run while private windows are open.
  IpcHandler {
    target: "media"
    function status(): string {
      return JSON.stringify({
        privatePids: Compositor.privatePids,
        players: Mpris.players.values.map((p) => ({ identity: p.identity, pid: root.playerPids[p.dbusName] ?? null, playing: p.isPlaying, hidden: root.isPrivate(p) })),
        shown: root.player?.identity ?? null,
        // Barcode health: the widget is visible, the monitor runs, last peak.
        active: root.active, monitor: peak.enabled, sink: Pipewire.defaultAudioSink?.name ?? null,
        peak: peak.peak, recent: Math.max(...root.levels),
      });
    }
  }

  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
  PwNodePeakMonitor { id: peak; node: Pipewire.defaultAudioSink; enabled: root.active && root.playing }

  // One clock for everything that moves in the widget (bars and record), so
  // a tick costs one redraw. 12 a second, and only while music plays: the
  // software renderer pays for every frame.
  property int ticks: 0
  Timer {
    interval: 83; repeat: true
    running: root.active && root.playing
    onTriggered: {
      root.ticks += 1;
      const raw = peak.peak;
      root.raw = root.raw.slice(1).concat([raw]);
      // Auto gain over the visible window: loud, compressed music sits in a
      // narrow band (0.28..0.48 at 23 % volume), which drew a flat block.
      // Stretch the band so beats show; a near-silent band stays low.
      let lo = 1, hi = 0;
      for (const r of root.raw) { if (r > 0) lo = Math.min(lo, r); hi = Math.max(hi, r); }
      const v = raw <= 0 ? 0 : hi - lo < 0.02 ? Math.min(1, Math.sqrt(raw)) : 0.12 + 0.88 * (raw - lo) / (hi - lo);
      root.levels = root.levels.slice(1).concat([v]);
    }
  }
  property var raw: new Array(historySize).fill(0)
  onPlayingChanged: if (playing) last = player; else { linger.restart(); raw = new Array(historySize).fill(0); levels = raw; }
  // Position in whole seconds: the read-out shows no more than that.
  Timer {
    interval: 1000; repeat: true; triggeredOnStart: true
    running: root.active && root.present
    onTriggered: root.position = Math.floor(root.player?.position ?? 0)
  }
}
