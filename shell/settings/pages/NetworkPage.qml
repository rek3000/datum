import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Wi-Fi list with join and forget, wired and tunnel devices, and VPNs.
// Passwords go to nmcli on stdin (--ask), never on the command line, and
// NetworkManager stores them. DATUM keeps no secrets.
Page {
  id: root
  property var nets: []          // [{ ssid, signal, security, inUse }]
  property var saved: []         // saved Wi-Fi connection names
  property var vpns: []          // [{ name, type, active }]
  property string joining: ""    // SSID whose password row is open
  property string status: ""

  function parse(line) { return line.replace(/\\:/g, "\u0001").split(":").map((s) => s.replace(/\u0001/g, ":")); }
  Process {
    id: scan
    command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        const by = {};
        for (const l of text.trim().split("\n")) {
          const f = root.parse(l); if (f.length < 4 || !f[1]) continue;
          const n = { inUse: f[0] === "*", ssid: f[1], signal: parseInt(f[2]) || 0, security: f[3] === "" || f[3] === "--" ? "" : f[3] };
          if (!by[n.ssid] || n.inUse || (!by[n.ssid].inUse && n.signal > by[n.ssid].signal)) by[n.ssid] = n;
        }
        root.nets = Object.values(by).sort((a, b) => b.inUse - a.inUse || b.signal - a.signal);
      }
    }
  }
  Process {
    id: conns
    command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "connection", "show"]
    stdout: StdioCollector {
      onStreamFinished: {
        const s = [], v = [];
        for (const l of text.trim().split("\n")) {
          const f = root.parse(l); if (f.length < 3) continue;
          if (f[1] === "802-11-wireless") s.push(f[0]);
          else if (f[1] === "vpn" || f[1] === "wireguard") v.push({ name: f[0], type: f[1], active: f[2] === "yes" });
        }
        root.saved = s; root.vpns = v;
      }
    }
  }
  function refresh() { if (!scan.running) scan.running = true; if (!conns.running) conns.running = true; }
  Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
  Connections { target: Network; function onDevicesChanged() { root.refresh(); } }

  Process {
    id: act
    property string what: ""
    stderr: StdioCollector { id: actErr }
    onExited: (code) => { root.status = code === 0 ? act.what + " · DONE" : act.what + " · FAILED: " + actErr.text.trim().split("\n").pop(); root.refresh(); }
  }
  function run(what, cmd) { if (act.running) return; act.what = what; act.command = cmd; root.status = what + " …"; act.running = true; }
  // Join with a password: nmcli --ask reads it from stdin.
  Process {
    id: join
    property string ssid: ""
    stdinEnabled: true
    stderr: StdioCollector { id: joinErr }
    onStarted: { write(pw.text + "\n"); pw.text = ""; }
    onExited: (code) => { root.status = code === 0 ? "JOINED " + ssid : "COULD NOT JOIN " + ssid + ": " + (joinErr.text.trim().split("\n").pop() || "wrong password?"); root.refresh(); }
  }
  function connect(n) {
    if (n.security && !saved.includes(n.ssid)) { joining = n.ssid; Qt.callLater(() => pw.forceActiveFocus()); return; }
    run("CONNECT " + n.ssid, saved.includes(n.ssid) ? ["nmcli", "connection", "up", "id", n.ssid] : ["nmcli", "device", "wifi", "connect", n.ssid]);
  }

  Section { tag: "A"; name: "WI-FI"; note: root.status || (Network.wifiEnabled ? root.nets.length + " NETWORKS" : "RADIO OFF") }
  SettingRow {
    label: "Wi-Fi"
    value: Network.ssid ? "CONNECTED TO " + Network.ssid : Network.wifiEnabled ? "NOT CONNECTED" : "OFF"
    Toggle { checked: Network.wifiEnabled; onToggled: (c) => Network.setWifi(c) }
  }
  Repeater {
    model: Network.wifiEnabled ? root.nets : []
    Column {
      id: net
      required property var modelData
      width: parent.width
      SettingRow {
        label: net.modelData.ssid
        caps: false
        hint: net.modelData.inUse ? "Connected." : root.saved.includes(net.modelData.ssid) ? "Saved." : ""
        value: net.modelData.signal + " %" + (net.modelData.security ? " · " + net.modelData.security : " · OPEN")
        Row {
          spacing: 6
          ConfirmButton {
            visible: root.saved.includes(net.modelData.ssid)
            onConfirmed: root.run("FORGET " + net.modelData.ssid, ["nmcli", "connection", "delete", "id", net.modelData.ssid])
          }
          Button {
            text: net.modelData.inUse ? "DISCONNECT" : "CONNECT"
            onClicked: net.modelData.inUse ? root.run("DISCONNECT " + net.modelData.ssid, ["nmcli", "connection", "down", "id", net.modelData.ssid]) : root.connect(net.modelData)
          }
        }
      }
      SettingRow {
        visible: root.joining === net.modelData.ssid
        label: "Password"
        hint: "Stored by NetworkManager, as in Plasma."
        Row {
          spacing: 6
          Rectangle {
            width: 260; height: 24; color: "transparent"
            border.width: pw.activeFocus ? 2 : Theme.hairline; border.color: Theme.ink
            TextInput {
              id: pw
              anchors.fill: parent; anchors.margins: 5
              echoMode: TextInput.Password
              font.family: Theme.mono; font.pixelSize: 12; color: Theme.ink
              onAccepted: joinBtn.clicked(null)
              Keys.onEscapePressed: { text = ""; root.joining = ""; }
            }
          }
          Button {
            id: joinBtn
            text: "JOIN"
            onClicked: {
              if (!pw.text || join.running) return;
              join.ssid = net.modelData.ssid;
              join.command = ["nmcli", "--ask", "device", "wifi", "connect", net.modelData.ssid];
              root.status = "JOINING " + net.modelData.ssid + " …"; root.joining = "";
              join.running = true;
            }
          }
        }
      }
    }
  }

  Section { tag: "B"; name: "DEVICES"; note: Network.hiddenCount + " BRIDGES HIDDEN" }
  Repeater {
    model: Network.devices
    SettingRow {
      required property var modelData
      label: modelData.name
      hint: modelData.connection
      value: modelData.type.toUpperCase() + " · " + modelData.state.toUpperCase()
      Toggle { visible: modelData.type !== "tun"; checked: modelData.up; onToggled: (c) => Network.setDevice(modelData.name, c) }
    }
  }

  Section { tag: "C"; name: "VPN"; note: root.vpns.length ? root.vpns.length + " SAVED" : "NONE SAVED" }
  Repeater {
    model: root.vpns
    SettingRow {
      required property var modelData
      label: modelData.name
      value: modelData.type.toUpperCase() + (modelData.active ? " · UP" : " · DOWN")
      Toggle { checked: modelData.active; onToggled: (c) => root.run((c ? "UP " : "DOWN ") + modelData.name, ["nmcli", "connection", c ? "up" : "down", "id", modelData.name]) }
    }
  }
}
