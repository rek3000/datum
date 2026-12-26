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

  readonly property int onCount: Displays.monitors.filter((m) => Displays.isOn(m)).length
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
        readonly property bool on: Displays.isOn(modelData)
        readonly property var modes: Displays.modes(modelData)          // largest first
        // ▶ is the next larger or faster mode. It stops at both ends.
        function setMode(d) {
          const at = Displays.modeIndex(modelData), p = modes[at + d];
          if (at >= 0 && p) Displays.change(modelData.name, { width: p.w, height: p.h, refresh: p.r });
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
            interactive: !mon.on || root.onCount > 1      // one screen must stay on
            opacity: interactive ? 1 : 0.45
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
            Cell { width: 24; height: 24; hitPad: 2; text: "◀"; onClicked: mon.setMode(1) }
            Label { text: root.currentMode(mon.modelData); width: 150; height: 24; horizontalAlignment: Text.AlignHCenter }
            Cell { width: 24; height: 24; hitPad: 2; text: "▶"; onClicked: mon.setMode(-1) }
          }
        }
        // Scale: 100%  125%  150%  200%
        Item {
          visible: mon.on
          width: parent.width; height: 28
          Label { anchors.verticalCenter: parent.verticalCenter; text: "Scale"; tone: "muted" }
          Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
              model: [1, 1.25, 1.5, 2].filter((s) => Displays.scales(mon.modelData).some((v) => Displays.sameScale(v, s)))
              Cell {
                required property var modelData
                height: 24; hitPad: 2
                text: Math.round(modelData * 100) + "%"
                kind: Math.abs(mon.modelData.scale - modelData) < 0.01 ? "inverse" : "occupied"
                onClicked: Displays.change(mon.modelData.name, { scale: modelData })
              }
            }
          }
        }
        Item {
          visible: mon.on
          readonly property var place: Displays.sideOf(Displays.monitors, mon.modelData.name)
          width: parent.width; height: place ? 16 : 0
          Label { visible: !!parent.place; anchors.verticalCenter: parent.verticalCenter; text: "Position"; tone: "muted" }
          Label { visible: !!parent.place; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; caps: false; tone: "muted"
            text: parent.place ? ({ left: "Left of ", right: "Right of ", above: "Above ", below: "Below " })[parent.place.side] + parent.place.other : "" }
        }
      }
    }
  }
}
