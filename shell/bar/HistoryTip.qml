import QtQuick
import Quickshell
import "../theme"
import "../primitives"
import "../services"

// Hover card under a bar readout: what the number did recently, drawn as a
// barcode (one bar per sample, in the data channel color: link for the
// network, store for the battery). Opens and
// closes as the other tips do (Tips.qml). kind: "net" | "battery".
PopupWindow {
  id: root
  property string kind: ""
  function hover(k, item) {
    const moved = kind !== k || anchor.item !== item;
    if (moved) Tips.leave(root);       // slid to the next readout
    kind = k; anchor.item = item;
    if (k === "battery") History.readBattery();
    Tips.enter(root);
  }
  function leave(item) { if (anchor.item === item) Tips.leave(root); }
  readonly property bool shown: Tips.current === root
  onShownChanged: { if (shown) place(); visible = shown; }
  function place() {
    anchor.rect.x = Theme.barLeft ? anchor.item.width + 7 : Math.round(anchor.item.width / 2 - implicitWidth / 2);
    anchor.rect.y = Theme.barLeft ? 0 : anchor.item.height + Theme.gapXs;
  }

  readonly property var series: kind === "net" ? History.netRx.map((v, i) => v + (History.netTx[i] ?? 0)) : History.battery
  readonly property real peak: Math.max(1, ...series)
  readonly property string title: kind === "net" ? ({ "ETH": "Ethernet", "WI-FI": "Wi-Fi" }[Network.summary] ?? "Offline") + " / last 2 min" : "Battery " + Power.percent + " % / last 6 h"
  readonly property var facts: kind === "net"
    ? [["Down", History.rate(History.netRx[History.netRx.length - 1] ?? 0)], ["Up", History.rate(History.netTx[History.netTx.length - 1] ?? 0)], ["Peak", History.rate(peak)]]
    : [["Low", Math.round(Math.min(...series.filter((v) => v >= 0), Power.percent)) + " %"], ["High", Math.round(Math.max(...series, Power.percent)) + " %"], ["6 h ago", series[0] >= 0 ? Math.round(series[0]) + " %" : "--"]]

  color: "transparent"
  implicitWidth: 353
  implicitHeight: card.height + 1     // spare column and row, see Panel.qml

  Box {
    id: card
    over: true
    width: 352
    height: col.implicitHeight
    color: Theme.paperRaised
    Column {
      id: col
      width: parent.width
      Item {
        width: parent.width; height: 24
        Label { x: Theme.gapM; height: parent.height; text: root.title; size: Theme.sizeCaption }
        Rule { anchors.bottom: parent.bottom; width: parent.width }
      }
      // Barcode: battery scale is 0-100, network scales to the peak.
      Item {
        width: parent.width; height: 52
        Row {
          id: bars
          // Newest sample on the right.
          anchors.right: parent.right; anchors.rightMargin: Theme.gapM
          anchors.bottom: parent.bottom; anchors.bottomMargin: 6
          spacing: root.kind === "net" ? 1 : 2
          Repeater {
            model: root.series
            Rectangle {
              required property var modelData
              width: Math.floor((card.width - 2 * Theme.gapM + bars.spacing) / Math.max(1, root.kind === "net" ? History.netSamples : root.series.length)) - bars.spacing
              height: modelData < 0 ? 1 : Math.max(1, 40 * modelData / (root.kind === "net" ? root.peak : 100))
              anchors.bottom: parent.bottom
              color: modelData < 0 ? Theme.inkFaint : root.kind === "net" ? Theme.link : Theme.store
            }
          }
        }
      }
      Rule { width: parent.width; faint: true }
      Row {
        x: Theme.gapM; height: 24; spacing: 10
        Repeater {
          model: root.facts
          Row {
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            Label { text: modelData[0] + " "; tone: "muted"; size: Theme.sizeCaption }
            Label { text: modelData[1]; caps: false; size: Theme.sizeCaption }
          }
        }
      }
    }
  }
}
