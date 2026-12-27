pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Network state from NetworkManager (nmcli). `nmcli monitor` pushes changes,
// so there is no polling except Wi-Fi signal while a panel watches it.
Singleton {
  id: root
  // Interfaces worth showing: Wi-Fi, Ethernet, VPN tunnels.
  // [{ name, type: "wifi"|"ethernet"|"tun", state, connection, up }]
  property var devices: []
  property int hiddenCount: 0          // bridges, veth, loopback
  property bool wifiEnabled: true
  property string ssid: ""
  property int signal: 0
  property bool watching: false        // panel open: refresh signal every 5 s

  // Short bar label for the main uplink.
  readonly property string summary: {
    const up = (t) => devices.find((d) => d.type === t && d.up);
    return up("ethernet") ? "ETH" : up("wifi") ? "WI-FI" : "OFF";
  }

  function refresh() { devs.running = true; radio.running = true; wifi.running = true; }
  function setWifi(on) { run(["nmcli", "radio", "wifi", on ? "on" : "off"]); }
  function setDevice(name, on) { run(["nmcli", "device", on ? "connect" : "disconnect", name]); }
  function run(cmd) { act.command = cmd; act.running = true; }

  Process { id: act; onExited: root.refresh() }

  Process {
    id: devs
    command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
    stdout: StdioCollector {
      onStreamFinished: {
        const out = []; let hidden = 0;
        for (const line of text.trim().split("\n")) {
          // nmcli -t escapes ':' inside fields as '\:'
          const f = line.replace(/\\:/g, "\u0001").split(":").map((s) => s.replace(/\u0001/g, ":"));
          if (f.length < 3) continue;
          const [name, type, state, conn] = f;
          if (type === "wifi" || type === "ethernet" && !name.startsWith("veth") || type === "tun" || type === "wireguard")
            out.push({ name, type: type === "wireguard" ? "tun" : type, state: state.replace(/ \(externally\)/, ""), connection: conn ?? "", up: state.startsWith("connected") });
          else if (type !== "wifi-p2p") hidden++;
        }
        const order = { ethernet: 0, wifi: 1, tun: 2 };
        root.devices = out.sort((a, b) => order[a.type] - order[b.type] || a.name.localeCompare(b.name));
        root.hiddenCount = hidden;
      }
    }
  }
  Process {
    id: radio
    command: ["nmcli", "radio", "wifi"]
    stdout: StdioCollector { onStreamFinished: root.wifiEnabled = text.trim() === "enabled" }
  }
  Process {
    id: wifi
    command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SSID", "device", "wifi", "list", "--rescan", "no"]
    stdout: StdioCollector {
      onStreamFinished: {
        const cur = text.split("\n").find((l) => l.startsWith("*"));
        if (!cur) { root.ssid = ""; root.signal = 0; return; }
        const f = cur.split(":");
        root.signal = parseInt(f[1]) || 0;
        root.ssid = f.slice(2).join(":").replace(/\\:/g, ":");
      }
    }
  }

  // Any NetworkManager event: refresh once, 300 ms later (events come in bursts).
  Process {
    id: monitor
    running: true
    // setpriv ends the helper with the shell, even after a crash.
    command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]
    stdout: SplitParser { onRead: debounce.restart() }
    onExited: restartMonitor.start()
  }
  Timer { id: restartMonitor; interval: 5000; onTriggered: monitor.running = true }
  Timer { id: debounce; interval: 300; onTriggered: root.refresh() }
  Timer { interval: 5000; repeat: true; running: root.watching; onTriggered: wifi.running = true }
  Component.onCompleted: refresh()
}
