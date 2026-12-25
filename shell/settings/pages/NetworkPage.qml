import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."
import "../../drawings"

// Wi-Fi list with join and forget, wired and tunnel devices, and VPNs.
// Passwords go to nmcli on stdin (--ask), never on the command line, and
// NetworkManager stores them. DATUM keeps no secrets.
Page {
  id: root
  stub: [["RADIO", Network.wifiEnabled ? "ON" : "OFF"], ["NEARBY", String(root.nets.length)]]
  // Rates and the path out, as in the Network panel.
  readonly property var uplink: Network.devices.find((d) => d.up && d.type === "ethernet") ?? Network.devices.find((d) => d.up && d.type === "wifi")
  readonly property real down: History.netRx.length ? History.netRx[History.netRx.length - 1] : 0
  readonly property real up: History.netTx.length ? History.netTx[History.netTx.length - 1] : 0
  function split(b) { const r = History.rate(b).split(" "); return { v: r[0], u: r[1] }; }
  hero: heroC
  Component {
    id: heroC
    Column {
      width: parent?.width ?? 0
      spacing: 10
      Item {
        width: parent.width; height: dn.height
        Figure { id: dn; caption: "Down"; value: root.split(root.down).v; unit: root.split(root.down).u; channel: Theme.link }
        Figure { x: 200; caption: "Up"; value: root.split(root.up).v; unit: root.split(root.up).u; channel: Theme.link }
      }
      Uplink {
        width: Math.min(parent.width, 520)
        via: root.uplink?.type ?? ""
        viaName: root.uplink ? (root.uplink.type === "wifi" ? Network.ssid : root.uplink.connection) : ""
        signal: Network.signal
        down: root.down; up: root.up
      }
    }
  }
  property var nets: []          // [{ ssid, signal, security, inUse }]
  property var saved: []         // saved Wi-Fi connection names
  property var vpns: []          // [{ name, type, active }]
  property string joining: ""    // SSID whose password row is open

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
    onExited: (code) => { if (code === 0) Status.done(act.what + " · done"); else Status.fail(act.what + " · failed: " + actErr.text.trim().split("\n").pop()); root.refresh(); }
  }
  function run(what, cmd) { if (act.running) return; act.what = what; act.command = cmd; Status.progress(what + " …", what.startsWith("Connecting") ? "connecting" : "busy"); act.running = true; }
  // Join with a password: nmcli --ask reads it from stdin.
  Process {
    id: join
    property string ssid: ""
    property string secret: ""
    stdinEnabled: true
    stderr: StdioCollector { id: joinErr }
    onStarted: { write(secret + "\n"); secret = ""; }
    onExited: (code) => { if (code === 0) Status.done("Joined " + ssid); else Status.fail("Could not join " + ssid + ": " + (joinErr.text.trim().split("\n").pop() || "wrong password?")); root.refresh(); }
  }
  function connect(n) {
    if (n.security && !saved.includes(n.ssid)) { joining = n.ssid; return; }
    run("Connecting to " + n.ssid, saved.includes(n.ssid) ? ["nmcli", "connection", "up", "id", n.ssid] : ["nmcli", "device", "wifi", "connect", n.ssid]);
  }
  function submit(ssid, text) {
    if (!text || join.running) return;
    join.ssid = ssid; join.secret = text;
    join.command = ["nmcli", "--ask", "device", "wifi", "connect", ssid];
    Status.progress("Joining " + ssid + " …", "connecting"); joining = "";
    join.running = true;
  }
  function cap(t) { return t ? t[0].toUpperCase() + t.slice(1) : t; }

  Section { name: "WI-FI" }
  SettingRow {
    label: "Wi-Fi"
    hint: Network.wifiEnabled && !Network.ssid ? "Not connected." : ""
    Toggle { checked: Network.wifiEnabled; onToggled: (c) => { Network.setWifi(c); Status.show("Wi-Fi · " + (c ? "on" : "off"), () => Network.setWifi(!c)); } }
  }
  Repeater {
    model: Network.wifiEnabled ? root.nets : []
    Item {
      id: net
      required property var modelData
      readonly property bool open: root.joining === modelData.ssid
      readonly property bool isSaved: root.saved.includes(modelData.ssid)
      width: parent.width
      height: row.height + (open ? pwRow.height : 0)
      // The row opens in place to take the password; ESC or CANCEL closes it.
      Rectangle {
        visible: net.open
        anchors.fill: parent; anchors.leftMargin: -12; anchors.rightMargin: -12
        color: "transparent"; border.width: 2; border.color: Theme.ink
      }
      SettingRow {
        id: row
        ring: !net.open
        bars: net.modelData.signal
        label: net.modelData.ssid
        hint: [net.modelData.inUse ? "Connected" : "", net.modelData.security || "Open", net.isSaved && !net.modelData.inUse ? "Saved" : ""].filter((x) => x).join(" · ")
        Row {
          visible: !net.open
          spacing: 6
          ConfirmButton {
            visible: net.isSaved
            onConfirmed: root.run("Forgetting " + net.modelData.ssid, ["nmcli", "connection", "delete", "id", net.modelData.ssid])
          }
          Button {
            text: net.modelData.inUse ? "DISCONNECT" : "CONNECT"
            onClicked: net.modelData.inUse ? root.run("Disconnecting " + net.modelData.ssid, ["nmcli", "connection", "down", "id", net.modelData.ssid]) : root.connect(net.modelData)
          }
        }
      }
      Column {
        id: pwRow
        visible: net.open
        y: row.height - 4
        width: parent.width
        spacing: 8
        onVisibleChanged: if (visible) pw.forceActiveFocus()
        Row {
          spacing: 8
          Rectangle {
            width: 340; height: 30; color: "transparent"
            border.width: pw.activeFocus ? Theme.focusRing : Theme.hairline; border.color: pw.activeFocus ? Theme.signal : Theme.ink
            TextInput {
              id: pw
              anchors.fill: parent; anchors.margins: 7
              echoMode: TextInput.Password
              font.family: Theme.mono; font.pixelSize: Theme.sizeBody; color: Theme.ink
              onAccepted: { root.submit(net.modelData.ssid, text); text = ""; }
              Keys.onEscapePressed: { text = ""; root.joining = ""; }
              Text {
                visible: !pw.text
                text: "Password"
                font.family: Theme.sans; font.pixelSize: Theme.sizeBody; color: Theme.inkMuted
                anchors.verticalCenter: parent.verticalCenter
              }
            }
          }
          Button { height: 30; text: "JOIN"; kind: "inverse"; onClicked: { root.submit(net.modelData.ssid, pw.text); pw.text = ""; } }
          Button { height: 30; text: "CANCEL"; onClicked: { pw.text = ""; root.joining = ""; } }
        }
        Text {
          text: "The password goes to NetworkManager."
          font.family: Theme.sans; font.pixelSize: Theme.sizeHint; color: Theme.inkMuted; renderType: Text.NativeRendering
        }
        Item { width: 1; height: 8 }
      }
    }
  }

  Section { name: "OTHER DEVICES"; note: Network.hiddenCount ? Network.hiddenCount + " HIDDEN" : "" }
  Repeater {
    model: Network.devices
    SettingRow {
      required property var modelData
      readonly property bool tunnel: modelData.type === "tun"
      label: modelData.type === "ethernet" ? "Ethernet" : modelData.type === "wifi" ? "Wi-Fi adapter" : root.cap(modelData.connection || modelData.name)
      hint: tunnel ? "Tunnel · managed by its own app"
                   : [modelData.name, modelData.connection, modelData.state].filter((x) => x).join(" · ")
      value: tunnel ? root.cap(modelData.state) : ""
      Toggle {
        visible: !tunnel
        checked: modelData.up
        onToggled: (c) => { Network.setDevice(modelData.name, c); Status.show(modelData.name + " · " + (c ? "on" : "off"), () => Network.setDevice(modelData.name, !c)); }
      }
    }
  }

  Section { visible: root.vpns.length > 0; name: "VPN"; note: root.vpns.length + " SAVED" }
  Repeater {
    model: root.vpns
    SettingRow {
      required property var modelData
      label: modelData.name
      hint: modelData.type === "wireguard" ? "WireGuard" : "VPN"
      Toggle { checked: modelData.active; onToggled: (c) => root.run((c ? "Connecting " : "Disconnecting ") + modelData.name, ["nmcli", "connection", c ? "up" : "down", "id", modelData.name]) }
    }
  }
}
