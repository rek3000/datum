pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Short history behind the bar readouts, shown when you hover them.
//   net: bytes per second down and up, one sample every 2 s, last 2 minutes.
//   battery: charge over the last 6 hours, from UPower's own history file.
// Values only explain the readout; the readout itself never changes.
Singleton {
  id: root
  readonly property int netSamples: 60
  property var netRx: []
  property var netTx: []
  property var lastNet: null

  FileView { id: netDev; path: "/proc/net/dev"; blockLoading: true }
  Timer {
    interval: 2000; repeat: true; running: true; triggeredOnStart: true
    onTriggered: {
      netDev.reload();
      let rx = 0, tx = 0;
      for (const l of netDev.text().split("\n").slice(2)) {
        const p = l.trim().split(/[:\s]+/);
        if (p.length < 10 || p[0] === "lo" || /^(veth|br-|docker|virbr)/.test(p[0])) continue;
        rx += Number(p[1]); tx += Number(p[9]);
      }
      if (rx + tx === 0) return;   // not read yet
      const now = Date.now();
      if (root.lastNet) {
        const dt = (now - root.lastNet.t) / 1000;
        if (dt > 0) {
          root.netRx = root.netRx.concat([Math.max(0, (rx - root.lastNet.rx) / dt)]).slice(-root.netSamples);
          root.netTx = root.netTx.concat([Math.max(0, (tx - root.lastNet.tx) / dt)]).slice(-root.netSamples);
        }
      }
      root.lastNet = { rx, tx, t: now };
    }
  }

  // Battery: UPower writes a line on every change to
  // /var/lib/upower/history-charge-<model>-<design Wh>.dat. 24 bins of 15 min.
  readonly property int batBins: 24
  property var battery: []          // percent per bin, oldest first; -1 = no data
  FileView { id: batFile; printErrors: false; blockLoading: true }
  Process {
    id: findBat
    command: ["sh", "-c", "ls -t /var/lib/upower/history-charge-$(cat /sys/class/power_supply/BAT*/model_name 2>/dev/null | head -1 | tr ' ' '_')-*.dat 2>/dev/null | head -1"]
    stdout: StdioCollector { onStreamFinished: { batFile.path = text.trim(); root.readBattery(); } }
  }
  function readBattery() {
    if (!batFile.path) { if (!findBat.running) findBat.running = true; return; }
    batFile.reload();
    const now = Date.now() / 1000, span = batBins * 900;
    const pts = batFile.text().split("\n").map((l) => l.split("\t"))
      .filter((p) => p.length >= 3 && p[2] !== "unknown").map((p) => [Number(p[0]), Number(p[1])]);
    const out = [];
    let i = 0, cur = -1;
    for (let b = 0; b < batBins; b++) {
      const end = now - span + (b + 1) * 900;
      while (i < pts.length && pts[i][0] <= end) cur = pts[i++][1];
      out.push(cur);
    }
    out[batBins - 1] = Power.percent;   // the last bin is now
    battery = out;
  }

  function rate(b) {
    return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s"
         : b >= 1024 ? Math.round(b / 1024) + " KB/s" : Math.round(b) + " B/s";
  }
}
