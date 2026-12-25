import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Battery: charge, time left, power draw, health and the power profile.
// All values come from UPower and power-profiles-daemon (shared with Plasma).
Panel {
  id: root
  keyMap: [["Profile", PowerProfiles.hasPerformanceProfile ? ["S", "B", "P"] : ["S", "B"],
            (i) => PowerProfiles.profile = [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance][i]]]
  onKey: (e) => {
    const p = ({ [Qt.Key_S]: PowerProfile.PowerSaver, [Qt.Key_B]: PowerProfile.Balanced, [Qt.Key_P]: PowerProfile.Performance })[e.key];
    if (p === undefined || (p === PowerProfile.Performance && !PowerProfiles.hasPerformanceProfile)) return;
    PowerProfiles.profile = p; e.accepted = true;
  }
  title: "Battery"

  readonly property var dev: Power.dev
  panelWidth: 340
  readonly property string draw: Math.abs(dev?.changeRate ?? 0) >= 0.1 ? Math.abs(dev.changeRate).toFixed(1) : ""
  readonly property string timeText: Power.discharging && dev?.timeToEmpty > 0 ? hm(dev.timeToEmpty) + " left"
    : Power.charging && dev?.timeToFull > 0 ? "Full in " + hm(dev.timeToFull) : ""
  function hm(s) {
    if (!(s > 0)) return "";
    const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
    return h > 0 ? h + " h " + String(m).padStart(2, "0") + " min" : m + " min";
  }
  // A key on the left, a value on the right; hidden when the value is empty.
  component Line: Item {
    property string key
    property string value
    visible: value !== ""
    width: parent.width; height: 22
    Label { anchors.verticalCenter: parent.verticalCenter; text: parent.key; tone: "muted" }
    Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: parent.value }
  }

  Column {
    width: parent.width

    // Charge and draw as hero figures, then the cell drawing. A leader runs
    // from the charge edge to the time left (or to full).
    Item {
      width: parent.width; height: charge.height
      Figure {
        id: charge
        caption: Power.stateText || "Charge"; value: Power.percent; unit: "%"
        channel: Theme.store; critical: Power.low
      }
      Figure {
        anchors.right: parent.right
        visible: root.draw !== ""
        caption: "Draw"; value: root.draw; unit: "W"
        channel: Theme.compute
      }
    }
    Item { width: 1; height: 8 }
    BatteryCell {
      id: cell
      width: parent.width; height: 40
      level: Power.percent; low: Power.low; critical: Power.critical; charging: Power.charging
    }
    Item {
      id: callout
      width: parent.width; height: root.timeText !== "" ? 34 : 6
      Leader {
        visible: root.timeText !== ""
        points: [[cell.fillEdge, 0], [cell.fillEdge, 22], [timeLabel.x - 6, 22]]
      }
      Label {
        id: timeLabel
        visible: root.timeText !== ""
        x: Math.min(cell.fillEdge + 16, parent.width - implicitWidth); y: 22 - height / 2
        text: root.timeText; caps: false
      }
    }
    Item { width: 1; height: 6 }
    Rule { width: parent.width }
    Item { width: 1; height: 6 }

    Line { key: "Energy"; value: root.dev?.energyCapacity > 0 ? root.dev.energy.toFixed(1) + " / " + root.dev.energyCapacity.toFixed(1) + " Wh" : "" }
    Line { key: "Health"; value: root.dev?.healthSupported ? Math.round(root.dev.healthPercentage) + " %" : "" }

    Item { width: 1; height: 8 }
    Rule { width: parent.width }
    Item { width: 1; height: 8 }

    // Power profile (power-profiles-daemon, shared with Plasma).
    Label { text: "Profile"; height: 22; verticalAlignment: Text.AlignVCenter }
    Item { width: 1; height: 4 }
    Row {
      width: parent.width
      spacing: 4
      Repeater {
        model: [
          { label: "Saver", value: PowerProfile.PowerSaver },
          { label: "Balanced", value: PowerProfile.Balanced },
          { label: "Performance", value: PowerProfile.Performance },
        ].filter((p) => p.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
        Cell {
          required property var modelData
          width: (parent.width - 8) / 3; height: 28
          text: modelData.label
          kind: PowerProfiles.profile === modelData.value ? "inverse" : "outline"
          onClicked: PowerProfiles.profile = modelData.value
        }
      }
    }

    Item { width: 1; height: 12 }
    Rule { width: parent.width; faint: true }
    Item { width: 1; height: 10 }
    Cell {
      width: parent.width; height: 28; kind: "outline"; text: "Power settings ▸"
      onClicked: { root.close(); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings", "power"]); }
    }
  }
}
