pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU %, memory %, CPU temperature, disk %. Polled every 2 s, only while
// something reads them (widgets are hidden when windows cover the desktop).
Singleton {
  id: root
  property bool active: false          // widgets set this while visible
  property int cpu: 0
  property var cpuPast: []             // the last samples, newest last
  property int mem: 0
  property int temp: 0
  property int disk: 0                 // % of / used
  // The temperature limit: the CPU sensor's own, else where the firmware shuts
  // the computer down, else 100. hot: within 2 degrees of it for 10 s, until it
  // is 5 degrees below. A short peak under load is normal and is not hot.
  property int tempLimit: 100
  property bool hot: false
  property int near: 0                 // samples in a row close to the limit
  onActiveChanged: near = 0

  property var last: null              // previous /proc/stat totals

  FileView { id: stat; path: "/proc/stat" }
  FileView { id: meminfo; path: "/proc/meminfo" }
  FileView { id: tempFile; path: root.tempPath; printErrors: false }
  // Disk use of /, every 30 s while visible (it changes slowly).
  Process {
    id: dfProc
    command: ["df", "-B1", "--output=size,used,avail", "/"]
    stdout: StdioCollector {
      onStreamFinished: {
        const p = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
        if (p.length === 3 && p[0] > 0) root.disk = Math.ceil(100 * p[1] / (p[1] + p[2]));   // as df Use%: reserved blocks excluded
      }
    }
  }
  Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: root.active; onTriggered: dfProc.running = true }

  // CPU sensor by name: AMD, Intel, then ARM and generic. The hwmon index
  // changes between boots, so look it up once. Empty when there is none.
  property string tempPath: ""
  Process {
    running: true
    command: ["sh", "-c", "for n in k10temp zenpower coretemp cpu_thermal acpitz; do for d in /sys/class/hwmon/hwmon*; do [ \"$(cat $d/name)\" = $n ] && [ -r $d/temp1_input ] && echo $d/temp1_input && break 2; done; done; [ -r $d/temp1_input ] || exit 0; cat $d/temp1_crit 2>/dev/null || for t in /sys/class/thermal/thermal_zone*/trip_point_*_type; do [ \"$(cat $t)\" = critical ] && cat ${t%type}temp && break; done"]
    stdout: StdioCollector { onStreamFinished: {
      const [path, limit] = text.trim().split("\n"), t = Math.round(Number(limit) / 1000);
      root.tempPath = path;
      if (t >= 80 && t <= 110) root.tempLimit = t;      // some firmware reports nonsense
    } }
  }

  Timer {
    interval: 2000; repeat: true; triggeredOnStart: true
    running: root.active
    onTriggered: {
      stat.reload(); meminfo.reload(); if (root.tempPath) tempFile.reload();
      const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
      const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0);
      if (root.last) {
        const dt = total - root.last.total, di = idle - root.last.idle;
        root.cpu = dt > 0 ? Math.round(100 * (dt - di) / dt) : 0;
        root.cpuPast = root.cpuPast.slice(-39).concat(root.cpu);
      }
      root.last = { total, idle };
      const m = {};
      for (const l of meminfo.text().split("\n")) { const p = l.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1]); }
      if (m.MemTotal) root.mem = Math.round(100 * (m.MemTotal - m.MemAvailable) / m.MemTotal);
      const t = parseInt(tempFile.text());
      if (isNaN(t)) return;
      root.temp = Math.round(t / 1000);
      root.near = root.temp >= root.tempLimit - 2 ? root.near + 1 : 0;
      if (root.near >= 5) root.hot = true;
      else if (root.temp < root.tempLimit - 5) root.hot = false;
    }
  }
}
