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
    caps: false
    hint: modelData.address
    value: (modelData.connected ? "CONNECTED" : modelData.pairing ? "PAIRING …" : modelData.paired ? "PAIRED" : "NEW")
         + (modelData.batteryAvailable ? " · BAT " + Math.round(modelData.battery * 100) + " %" : "")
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

  Section { tag: "A"; name: "ADAPTER"; note: root.adapter ? root.adapter.name : "NO ADAPTER" }
  SettingRow {
    label: "Bluetooth"
    dim: !root.adapter
    value: !root.adapter ? "NOT FOUND" : root.adapter.enabled ? "ON" : "OFF"
    Toggle { checked: root.adapter?.enabled ?? false; onToggled: (c) => { if (root.adapter) root.adapter.enabled = c; } }
  }
  SettingRow {
    label: "Scan for devices"
    hint: "Finds devices in pairing mode. Stops when you leave this page."
    dim: !(root.adapter?.enabled ?? false)
    value: root.adapter?.discovering ? "SCANNING …" : ""
    Toggle { checked: root.adapter?.discovering ?? false; onToggled: (c) => { if (root.adapter?.enabled) root.adapter.discovering = c; } }
  }

  Section { tag: "B"; name: "MY DEVICES"; note: root.paired.length + " PAIRED" }
  Repeater { model: root.paired; DeviceRow {} }

  Section { tag: "C"; name: "NEARBY"; note: root.found.length ? root.found.length + " FOUND" : "TURN ON SCAN TO FIND DEVICES" }
  Repeater { model: root.found; DeviceRow {} }
}
