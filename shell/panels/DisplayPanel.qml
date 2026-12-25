import QtQuick
import Quickshell
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Screens: on/off, mode (resolution and refresh), scale. Every change
// applies at once and reverts after 15 s unless you press KEEP.
Panel {
  id: root
  title: "Display"
  panelWidth: 360
  function settings() { close(); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/datum", "settings", "displays"]); }
  keyMap: Displays.pendingConfirm ? [["Keep", "K", () => Displays.keep()], ["Revert", "R", () => Displays.revert()]]
                                  : [["Settings", "S", () => settings()]]
  onKey: (e) => {
    if (Displays.pendingConfirm && e.key === Qt.Key_K) Displays.keep();
    else if (Displays.pendingConfirm && e.key === Qt.Key_R) Displays.revert();
    else if (!Displays.pendingConfirm && e.key === Qt.Key_S) settings();
    else return;
    e.accepted = true;
  }
  onVisibleChanged: if (visible) Displays.refresh()

  readonly property var scales: [1, 1.25, 1.5, 2]
  function modeLabel(s) { return s.replace(/x/, " × ").replace(/@([\d.]+)Hz/, (_, r) => " @ " + Math.round(parseFloat(r))); }
  function currentMode(m) { return m.width + " × " + m.height + " @ " + Math.round(m.refresh); }

  Column {
    width: parent.width
    spacing: 0

    // Keep or revert bar while a change is pending.
    Rectangle {
      visible: Displays.pendingConfirm
      width: parent.width; height: 30
      color: Theme.signal
      Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "Keep changes? Reverting in " + Displays.countdown; tone: "onSignal" }
      Row {
        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Cell { height: 24; hitPad: 2; text: "REVERT"; kind: "outline"; onClicked: Displays.revert() }
        Cell { height: 24; hitPad: 2; text: "KEEP"; kind: "inverse"; onClicked: Displays.keep() }
      }
    }
    Item { visible: Displays.pendingConfirm; width: 1; height: 10 }

    // The layout as drawn hardware, to scale.
    Screens { width: parent.width; height: 150; monitors: Displays.monitors }
    Item { width: 1; height: 10 }
    Rule { width: parent.width }
    Item { width: 1; height: 10 }

    Repeater {
      model: Displays.monitors
      Column {
        id: mon
        required property var modelData
        required property int index
        width: parent.width
        spacing: 6
        bottomPadding: 12
        readonly property var modes: [...new Set(modelData.modes)]
        readonly property int modeIndex: Math.max(0, modes.findIndex((s) => { const p = s.match(/(\d+)x(\d+)@([\d.]+)/); return p && +p[1] === modelData.width && +p[2] === modelData.height && Math.abs(+p[3] - modelData.refresh) < 0.5; }))
        function setMode(i) {
          const p = modes[(i + modes.length) % modes.length].match(/(\d+)x(\d+)@([\d.]+)/);
          Displays.change(modelData.name, { width: +p[1], height: +p[2], refresh: +p[3] });
        }

        Rule { visible: mon.index > 0; width: parent.width; faint: true }
        Item {
          width: parent.width; height: 28
          Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: mon.modelData.name; strong: true }
          }
          Label {
            x: 90; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 90 - 44; elide: Text.ElideRight
            text: (mon.modelData.make + " " + mon.modelData.model).trim(); tone: "muted"; caps: false; size: Theme.sizeCaption
          }
          Cell {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 40; height: 22; hitPad: 3
            text: mon.modelData.disabled ? "OFF" : "ON"
            kind: mon.modelData.disabled ? "outline" : "inverse"
            onClicked: Displays.change(mon.modelData.name, { disabled: !mon.modelData.disabled })
          }
        }
        // Mode: ◀ 1920 × 1080 @ 100 ▶
        Item {
          visible: !mon.modelData.disabled
          width: parent.width; height: 28
          Label { anchors.verticalCenter: parent.verticalCenter; text: "Mode"; tone: "muted" }
          Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Cell { width: 24; height: 24; hitPad: 2; text: "◀"; onClicked: mon.setMode(mon.modeIndex + 1) }
            Label { text: root.currentMode(mon.modelData); width: 150; height: 24; horizontalAlignment: Text.AlignHCenter }
            Cell { width: 24; height: 24; hitPad: 2; text: "▶"; onClicked: mon.setMode(mon.modeIndex - 1) }
          }
        }
        // Scale: 1  1.25  1.5  2
        Item {
          visible: !mon.modelData.disabled
          width: parent.width; height: 28
          Label { anchors.verticalCenter: parent.verticalCenter; text: "Scale"; tone: "muted" }
          Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
              model: root.scales
              Cell {
                required property var modelData
                height: 24; hitPad: 2
                text: String(modelData)
                kind: Math.abs(mon.modelData.scale - modelData) < 0.01 ? "inverse" : "occupied"
                onClicked: Displays.change(mon.modelData.name, { scale: modelData })
              }
            }
          }
        }
        Item {
          visible: !mon.modelData.disabled
          width: parent.width; height: 16
          Label { anchors.verticalCenter: parent.verticalCenter; text: "Position"; tone: "muted" }
          Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: mon.modelData.x + ", " + mon.modelData.y; tone: "muted" }
        }
      }
    }
  }
}
