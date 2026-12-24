pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU %, memory %, CPU temperature, kernel. Polled every 2 s, only while
// something reads them (widgets are hidden when windows cover the desktop).
Singleton {
  id: root
  property bool active: false          // widgets set this while visible
  property int cpu: 0
  property int mem: 0
  property int temp: 0
  property int disk: 0                 // % of / used
  property string diskUsed: ""
  property string diskSize: ""
  property string load: ""             // 1 min load average
  readonly property int cores: coresProc.count
  readonly property string kernel: kernelFile.text().trim()

  property var last: null              // previous /proc/stat totals

  FileView { id: kernelFile; path: "/proc/sys/kernel/osrelease"; blockLoading: true }
  FileView { id: stat; path: "/proc/stat" }
  FileView { id: meminfo; path: "/proc/meminfo" }
  FileView { id: tempFile; path: root.tempPath; printErrors: false }
  FileView { id: loadFile; path: "/proc/loadavg" }
  Process {
    id: coresProc
    property int count: 0
    running: true
    command: ["nproc"]
    stdout: StdioCollector { onStreamFinished: coresProc.count = parseInt(text) || 0 }
  }
  // Disk use of /, every 30 s while visible (it changes slowly).
  Process {
    id: dfProc
    command: ["df", "-B1", "--output=size,used,avail", "/"]
    stdout: StdioCollector {
      onStreamFinished: {
        const p = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
        if (p.length === 3 && p[0] > 0) {
          root.disk = Math.ceil(100 * p[1] / (p[1] + p[2]));   // as df Use%: reserved blocks excluded
          const g = (b) => Math.round(b / 1073741824) + "G";
          root.diskUsed = g(p[1]); root.diskSize = g(p[0]);
        }
      }
    }
  }
  Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: root.active; onTriggered: dfProc.running = true }

  // k10temp's hwmon index changes between boots; find it by name once.
  property string tempPath: ""
  Process {
    running: true
    command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do [ \"$(cat $d/name)\" = k10temp ] && echo $d/temp1_input && break; done"]
    stdout: StdioCollector { onStreamFinished: root.tempPath = text.trim() }
  }

  Timer {
    interval: 2000; repeat: true; triggeredOnStart: true
    running: root.active
    onTriggered: {
      stat.reload(); meminfo.reload(); loadFile.reload(); if (root.tempPath) tempFile.reload();
      root.load = loadFile.text().split(" ")[0] ?? "";
      const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
      const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0);
      if (root.last) {
        const dt = total - root.last.total, di = idle - root.last.idle;
        root.cpu = dt > 0 ? Math.round(100 * (dt - di) / dt) : 0;
      }
      root.last = { total, idle };
      const m = {};
      for (const l of meminfo.text().split("\n")) { const p = l.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1]); }
      if (m.MemTotal) root.mem = Math.round(100 * (m.MemTotal - m.MemAvailable) / m.MemTotal);
      const t = parseInt(tempFile.text());
      if (!isNaN(t)) root.temp = Math.round(t / 1000);
    }
  }
}
