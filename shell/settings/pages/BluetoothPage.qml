import QtQuick
import Quickshell.Bluetooth
import "../../theme"
import "../../primitives"
import ".."

// BlueZ through Quickshell: radio on/off, scan, pair, connect, forget.
Page {
  id: root
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property var devices: (adapter?.devices?.values ?? []).slice()
    .filter((d) => d.paired || d.name)                      // unnamed scan noise hidden
    .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name ?? "").localeCompare(b.name ?? ""))
  readonly property var paired: devices.filter((d) => d.paired)
  readonly property var found: devices.filter((d) => !d.paired)

  // Stop scanning when the page closes.
  Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

  component DeviceRow: SettingRow {
    id: row
    required property var modelData
    dim: !(root.adapter?.enabled ?? false)
    label: modelData.name || modelData.address
    hint: [modelData.connected ? "Connected" : modelData.pairing ? "Pairing …" : modelData.paired ? "Paired" : "",
           modelData.batteryAvailable ? "battery " + Math.round(modelData.battery * 100) + " %" : "",
           modelData.address].filter((x) => x).join(" · ")
    Row {
      spacing: 6
      ConfirmButton { visible: row.modelData.paired; onConfirmed: row.modelData.forget() }
      Button {
        text: row.modelData.connected ? "DISCONNECT" : row.modelData.paired ? "CONNECT" : row.modelData.pairing ? "CANCEL" : "PAIR"
        onClicked: {
          const d = row.modelData;
          if (d.connected) d.disconnect();
          else if (d.paired) d.connect();
          else if (d.pairing) d.cancelPair();
          else { d.trusted = true; d.pair(); }
        }
      }
    }
  }

  Section { name: "ADAPTER"; note: root.adapter ? root.adapter.name : "NO ADAPTER" }
  SettingRow {
    label: "Bluetooth"
    dim: !root.adapter
    hint: root.adapter ? "" : "No adapter found."
    Toggle { checked: root.adapter?.enabled ?? false; onToggled: (c) => { if (root.adapter) root.adapter.enabled = c; } }
  }
  SettingRow {
    label: "Scan for devices"
    hint: root.adapter?.discovering ? "Scanning … Stops when you leave this page." : "Finds devices in pairing mode. Stops when you leave this page."
    dim: !(root.adapter?.enabled ?? false)
    Toggle { checked: root.adapter?.discovering ?? false; onToggled: (c) => { if (root.adapter?.enabled) root.adapter.discovering = c; } }
  }

  Section { name: "PAIRED" }
  SettingRow { visible: !root.paired.length; label: "No paired devices" }
  Repeater { model: root.paired; DeviceRow {} }

  Section { name: "NEARBY" }
  SettingRow { visible: !root.found.length; label: root.adapter?.discovering ? "Looking for devices …" : "Turn on the scan to find devices" }
  Repeater { model: root.found; DeviceRow {} }
}
