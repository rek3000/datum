import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Real interfaces with ON/OFF cells. Wi-Fi toggles the radio, Ethernet
// connects or disconnects the device. VPN tunnels are shown, not switched
// (their own clients own them).
Panel {
  id: root
  title: "Network"
  panelWidth: 340
  keyMap: [["Wi-Fi", "W", () => Network.setWifi(!Network.wifiEnabled)]]
  onKey: (e) => { if (e.key === Qt.Key_W) { Network.setWifi(!Network.wifiEnabled); e.accepted = true; } }
  onVisibleChanged: { Network.watching = visible; if (visible) Network.refresh(); }

  readonly property var uplink: Network.devices.find((d) => d.up && d.type === "ethernet") ?? Network.devices.find((d) => d.up && d.type === "wifi")
  readonly property real down: History.netRx.length ? History.netRx[History.netRx.length - 1] : 0
  readonly property real up: History.netTx.length ? History.netTx[History.netTx.length - 1] : 0
  function split(b) { const r = History.rate(b).split(" "); return { v: r[0], u: r[1] }; }

  Column {
    width: parent.width
    // Rates as hero figures, then the path out as a drawing.
    Item {
      width: parent.width; height: dn.height
      Figure { id: dn; caption: "Down"; value: root.split(root.down).v; unit: root.split(root.down).u; channel: Theme.link }
      Figure { anchors.right: parent.right; caption: "Up"; value: root.split(root.up).v; unit: root.split(root.up).u; channel: Theme.link }
    }
    Item { width: 1; height: 10 }
    Uplink {
      width: parent.width
      via: root.uplink?.type ?? ""
      viaName: root.uplink ? (root.uplink.type === "wifi" ? Network.ssid : root.uplink.connection) : ""
      signal: Network.signal
      down: root.down; up: root.up
      live: root.visible
    }
    Item { width: 1; height: 6 }
    Rule { width: parent.width }
    Repeater {
      model: Network.devices
      Item {
        required property var modelData
        readonly property bool wifi: modelData.type === "wifi"
        readonly property bool on: wifi ? Network.wifiEnabled : modelData.up
        readonly property bool switchable: modelData.type !== "tun"
        width: parent.width; height: 30
        Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.name }
        Row {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          spacing: 8
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.up && modelData.type !== "tun" && modelData.connection ? modelData.connection : modelData.state
            tone: "muted"; caps: !(modelData.up && modelData.type !== "tun")
            width: Math.min(implicitWidth, 150); elide: Text.ElideRight
          }
          Cell {
            width: 40; height: 22; hitPad: 3
            text: parent.parent.on ? "ON" : "OFF"
            kind: parent.parent.on ? "inverse" : "outline"
            interactive: parent.parent.switchable
            onClicked: parent.parent.wifi ? Network.setWifi(!Network.wifiEnabled) : Network.setDevice(modelData.name, !modelData.up)
          }
        }
        Rule { anchors.bottom: parent.bottom; width: parent.width; faint: true }
      }
    }
    Item { width: 1; height: 10 }
    Item {
      visible: Network.ssid !== ""
      width: parent.width; height: 20
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Signal"; tone: "muted" }
      TickScale { anchors.right: sig.left; anchors.rightMargin: 10; anchors.bottom: parent.bottom; width: 150; value: Network.signal; mode: "marker" }
      Label { id: sig; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: String(Network.signal).padStart(2, "0") }
    }
    Label {
      visible: Network.hiddenCount > 0
      topPadding: 8
      text: "+" + Network.hiddenCount + " bridges and virtual links hidden"
      tone: "faint"; size: Theme.sizeCaption
    }
  }
}
