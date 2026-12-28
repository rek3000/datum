import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Screens: on/off, resolution, refresh rate, scale, position. Every change
// applies at once and reverts after 15 s unless you press KEEP.
Panel {
  id: root
  title: "Display"
  panelWidth: 360
  keyMap: Displays.pendingConfirm ? [["Keep", "K", () => Displays.keep()], ["Revert", "R", () => Displays.revert()]]
                                  : [["Settings", "S", () => settings("displays")]]
  onKey: (e) => {
    if (Displays.pendingConfirm && e.key === Qt.Key_K) Displays.keep();
    else if (Displays.pendingConfirm && e.key === Qt.Key_R) Displays.revert();
    else if (!Displays.pendingConfirm && e.key === Qt.Key_S) settings("displays");
    else return;
    e.accepted = true;
  }
  onVisibleChanged: if (visible) Displays.refresh()

  // One screen shows its settings at a time, so the card fits a small screen.
  property string picked: ""
  readonly property string openName: (Displays.monitors.find((m) => m.name === picked && Displays.isOn(m)) ?? Displays.monitors.find((m) => m.name === Screens.primary?.name && Displays.isOn(m)) ?? Displays.monitors.find((m) => Displays.isOn(m)))?.name ?? ""
  readonly property int onCount: Displays.monitors.filter((m) => Displays.isOn(m)).length

  // Label on the left, dropdown on the right.
  component Pick: Item {
    id: pick
    property string label
    property alias options: drop.options
    property alias index: drop.index
    signal picked(int index)
    width: parent?.width ?? 0; height: drop.height
    Label { height: Theme.controlM; verticalAlignment: Text.AlignVCenter; text: pick.label; tone: "muted" }
    Dropdown { id: drop; anchors.right: parent.right; inline: true; textWidth: 200; onPicked: (i) => pick.picked(i) }
  }

  Column {
    width: parent.width
    spacing: 0

    // Keep or revert bar while a change is pending.
    Rectangle {
      visible: Displays.pendingConfirm
      width: parent.width; height: Theme.controlM
      color: Theme.signal
      Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "Reverts in " + Displays.countdown + " s"; caps: false; tone: "onSignal" }
      Row {
        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Button { height: 24; hitPad: 2; text: "REVERT"; kind: "active"; line: Theme.hairline; stroke: Theme.onSignal; onClicked: Displays.revert() }
        Button { height: 24; hitPad: 2; text: "KEEP"; primary: true; onClicked: Displays.keep() }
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
        bottomPadding: open ? 12 : 6
        readonly property bool on: Displays.isOn(modelData)
        readonly property bool open: modelData.name === root.openName
        readonly property var sizes: Displays.resolutions(modelData)
        readonly property var rates: Displays.rates(modelData, modelData.width, modelData.height)
        readonly property var scales: Displays.scales(modelData)
        readonly property var places: Displays.places(Displays.monitors, modelData.name)
        function set(fields, anchor) { Displays.change(modelData.name, fields, anchor); }

        Rule { visible: mon.index > 0; width: parent.width; faint: true }
        Item {
          width: parent.width; height: 28
          Label { id: nameLabel; anchors.verticalCenter: parent.verticalCenter; text: mon.modelData.name; strong: true }
          Label { visible: mon.on && root.onCount > 1; anchors.left: nameLabel.right; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; size: Theme.sizeCaption; text: mon.open ? "▼" : "▶"; tone: "muted" }
          MouseArea { anchors.fill: parent; enabled: mon.on && root.onCount > 1; cursorShape: Qt.PointingHandCursor; onClicked: { Popup.close(); root.picked = mon.modelData.name; } }
          Label {
            x: nameLabel.width + 28; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 56; elide: Text.ElideRight
            text: (mon.modelData.make + " " + mon.modelData.model).trim(); tone: "muted"; caps: false; size: Theme.sizeCaption
            Tip { text: parent.truncated ? parent.text : "" }
          }
          Toggle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            enabled: !mon.on || root.onCount > 1      // one screen must stay on
            checked: !mon.modelData.disabled
            onToggled: (c) => mon.set({ disabled: !c })
          }
        }
        Pick {
          visible: mon.on && mon.open; label: "Resolution"
          options: mon.sizes.map((p) => p.w + " × " + p.h)
          index: mon.sizes.findIndex((p) => p.w === mon.modelData.width && p.h === mon.modelData.height)
          onPicked: (i) => mon.set(Displays.sized(mon.modelData, mon.sizes[i]))
        }
        Pick {
          visible: mon.on && mon.open; label: "Refresh rate"
          options: mon.rates.map((r) => Displays.rateText(r))
          index: mon.rates.indexOf(Displays.nearest(mon.rates, mon.modelData.refresh))
          onPicked: (i) => mon.set({ refresh: mon.rates[i] })
        }
        Pick {
          visible: mon.on && mon.open; label: "Scale"
          options: mon.scales.map((s) => Math.round(s * 100) + "%")
          index: mon.scales.findIndex((s) => Displays.sameScale(s, mon.modelData.scale))
          onPicked: (i) => mon.set({ scale: mon.scales[i] })
        }
        Pick {
          visible: mon.on && mon.open && mon.places.length > 0; label: "Position"
          options: mon.places.map((p) => p.text)
          index: Displays.placeIndex(Displays.monitors, mon.modelData.name)
          onPicked: (i) => { const p = mon.places[i]; mon.set(Displays.beside(Displays.monitors, mon.modelData.name, p.other, p.side), p.other); }
        }
        Item {
          visible: !mon.modelData.disabled && mon.modelData.mirror !== ""
          width: parent.width; height: 28
          Label { anchors.verticalCenter: parent.verticalCenter; caps: false; tone: "muted"; text: "Mirrors " + mon.modelData.mirror }
          Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; height: 24; hitPad: 2; text: "STOP"; onClicked: mon.set({ mirror: "" }) }
        }
      }
    }
  }
}
