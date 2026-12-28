import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Real interfaces with switches. Wi-Fi toggles the radio, Ethernet
// connects or disconnects the device. VPN tunnels are shown, not switched
// (their own clients own them).
Panel {
  id: root
  title: "Network"
  keyMap: [["Wi-Fi", "W", () => Network.setWifi(!Network.wifiEnabled)]].concat(wired ? [["Ethernet", "E", () => switchWired()]] : [])
  onKey: (e) => {
    if (e.key === Qt.Key_W) Network.setWifi(!Network.wifiEnabled);
    else if (e.key === Qt.Key_E && wired) switchWired();
    else return;
    e.accepted = true;
  }
  // The first Ethernet port with a cable in it.
  readonly property var wired: Network.devices.find((d) => d.type === "ethernet" && d.state !== "unavailable") ?? null
  function switchWired() { Network.setDevice(wired.name, !wired.up); }
  // "Wi-Fi" or "Ethernet"; the device name only tells two of a kind apart.
  function label(d) {
    if (d.type === "tun") return d.name;
    const kind = d.type === "wifi" ? "Wi-Fi" : "Ethernet";
    return Network.devices.filter((x) => x.type === d.type).length > 1 ? kind + " " + d.name : kind;
  }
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
      signal: Network.signal
      down: root.down; up: root.up
      live: root.visible
    }
    Item { width: 1; height: 8 }
    Rule { width: parent.width }
    Repeater {
      model: Network.devices
      Item {
        required property var modelData
        readonly property bool wifi: modelData.type === "wifi"
        readonly property bool on: wifi ? Network.wifiEnabled : modelData.up
        readonly property bool switchable: modelData.type !== "tun"
        width: parent.width; height: Theme.controlM
        Label { anchors.verticalCenter: parent.verticalCenter; text: root.label(modelData); caps: modelData.type !== "tun" }
        Row {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          spacing: 8
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.up && modelData.type !== "tun" && modelData.connection ? modelData.connection : modelData.state
            tone: "muted"; caps: !(modelData.up && modelData.type !== "tun")
            width: Math.min(implicitWidth, 150); elide: Text.ElideRight
            Tip { text: parent.truncated ? parent.text : "" }
          }
          Toggle {
            visible: parent.parent.switchable
            enabled: parent.parent.wifi || modelData.state !== "unavailable"      // no cable
            checked: parent.parent.on
            onToggled: parent.parent.wifi ? Network.setWifi(!Network.wifiEnabled) : Network.setDevice(modelData.name, !modelData.up)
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
      caps: false; tone: "muted"; size: Theme.sizeCaption
    }
    Item { width: 1; height: 12 }
    Button { width: parent.width; text: "Network settings ▸"; onClicked: root.settings("network") }
  }
}
