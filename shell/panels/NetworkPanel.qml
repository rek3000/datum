import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Real interfaces with ON/OFF cells. Wi-Fi toggles the radio, Ethernet
// connects or disconnects the device. VPN tunnels are shown, not switched
// (their own clients own them).
Panel {
  id: root
  title: "Network"
  right: Network.summary
  keyMap: [["Wi-Fi", "W"]]
  onKey: (e) => { if (e.key === Qt.Key_W) { Network.setWifi(!Network.wifiEnabled); e.accepted = true; } }
  onVisibleChanged: { Network.watching = visible; if (visible) Network.refresh(); }

  Column {
    width: parent.width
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
            width: 34; height: 18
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
