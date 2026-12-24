import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../theme"
import "../primitives"
import "../services"

// Battery: charge, time left, power draw, health and the power profile.
// All values come from UPower and power-profiles-daemon (shared with Plasma).
Panel {
  id: root
  keyMap: [["Profile", "S B P"]]
  onKey: (e) => {
    const p = ({ [Qt.Key_S]: PowerProfile.PowerSaver, [Qt.Key_B]: PowerProfile.Balanced, [Qt.Key_P]: PowerProfile.Performance })[e.key];
    if (p === undefined || (p === PowerProfile.Performance && !PowerProfiles.hasPerformanceProfile)) return;
    PowerProfiles.profile = p; e.accepted = true;
  }
  title: "Battery"
  right: Power.stateText

  readonly property var dev: Power.dev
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

    // Charge: big number and a 20-step meter. Red only when low on battery.
    Item {
      width: parent.width; height: 38
      Text {
        id: pct
        anchors.verticalCenter: parent.verticalCenter
        text: Power.percent
        transform: Settle { value: Power.percent; distance: 6 }
        color: Power.low ? Theme.signal : Theme.ink
        font.family: Theme.display; font.pixelSize: Theme.sizePage; font.weight: Font.Medium
        font.features: { "tnum": 1 }
        renderType: Text.NativeRendering
      }
      Label { anchors.left: pct.right; anchors.leftMargin: 4; anchors.baseline: pct.baseline; text: "%"; tone: "muted" }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
          model: 20
          Rectangle {
            required property int index
            readonly property bool on: index < Math.round(Power.percent / 5)
            width: 6; height: 16
            color: on ? (Power.low ? Theme.signal : Theme.ink) : "transparent"
            border.width: on ? 0 : Theme.hairline; border.color: Theme.inkFaint
          }
        }
      }
    }
    Item { width: 1; height: 6 }
    Rule { width: parent.width }
    Item { width: 1; height: 6 }

    Line { key: "Time left"; value: Power.discharging ? root.hm(root.dev?.timeToEmpty) : "" }
    Line { key: "Full in"; value: Power.charging ? root.hm(root.dev?.timeToFull) : "" }
    Line { key: "Power draw"; value: Math.abs(root.dev?.changeRate ?? 0) >= 0.1 ? Math.abs(root.dev.changeRate).toFixed(1) + " W" : "" }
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
          width: (parent.width - 8) / 3; height: 22
          text: modelData.label
          kind: PowerProfiles.profile === modelData.value ? "inverse" : "outline"
          onClicked: PowerProfiles.profile = modelData.value
        }
      }
    }

    Item { width: 1; height: 12 }
    Rule { width: parent.width; faint: true }
    Item {
      width: parent.width; height: 26
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: "Power settings ▸"
        MouseArea {
          anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
          onClicked: { root.close(); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings", "power"]); }
        }
      }
    }
  }
}
