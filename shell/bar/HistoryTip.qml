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
    ? [["Down", History.rate(History.netRx[History.netRx.length - 1] ?? 0)], ["Up", History.rate(History.netTx[History.netTx.length - 1] ?? 0)]]
    : [["6 h ago", series[0] >= 0 ? Math.round(series[0]) + " %" : "--"]]
  // The highest and the lowest value, written at their own bars. The newest of
  // equal ones. The network has no lowest: it is almost always nothing.
  readonly property int highAt: series.length && Math.max(...series) > 0 ? series.lastIndexOf(Math.max(...series)) : -1
  readonly property int lowAt: {
    const known = series.filter((v) => v >= 0);
    return kind === "battery" && known.length && Math.min(...known) < Math.max(...known) ? series.lastIndexOf(Math.min(...known)) : -1;
  }
  function say(v) { return kind === "net" ? History.rate(v) : Math.round(v) + " %"; }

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
        width: parent.width; height: root.kind === "net" ? 66 : 84
        Row {
          id: bars
          // Newest sample on the right.
          anchors.right: parent.right; anchors.rightMargin: Theme.gapM
          anchors.bottom: parent.bottom; anchors.bottomMargin: root.kind === "net" ? 6 : 24
          height: 40
          spacing: root.kind === "net" ? 1 : 2
          readonly property int barW: Math.floor((card.width - 2 * Theme.gapM + spacing) / Math.max(1, root.kind === "net" ? History.netSamples : root.series.length)) - spacing
          function tall(v) { return v < 0 ? 1 : Math.max(1, 40 * v / (root.kind === "net" ? root.peak : 100)); }
          Repeater {
            model: root.series
            Rectangle {
              required property var modelData
              width: bars.barW; height: bars.tall(modelData)
              anchors.bottom: parent.bottom
              color: modelData < 0 ? Theme.inkFaint : root.kind === "net" ? Theme.link : Theme.store
            }
          }
        }
        // A word at a bar: above for the highest, below for the lowest.
        component Note: Item {
          property int at: -1
          property string word: ""
          property bool below: false
          visible: at >= 0
          x: bars.x + at * (bars.barW + bars.spacing) + Math.floor(bars.barW / 2)
          y: below ? bars.y + 42 : bars.y - 4
          // The line from the word to the top of its bar.
          Rule { vertical: true; height: parent.below ? 4 : Math.max(2, 42 - bars.tall(root.series[parent.at] ?? 0)) }
          Label {
            x: Math.max(Theme.gapM - parent.x, Math.min(card.width - Theme.gapM - width - parent.x, -Math.round(width / 2)))
            y: parent.below ? 4 : -height
            text: parent.word + " " + (parent.at >= 0 ? root.say(root.series[parent.at]) : ""); size: Theme.sizeCaption; caps: false
          }
        }
        Note { at: root.highAt; word: root.kind === "net" ? "Peak" : "High" }
        Note { at: root.lowAt; word: "Low"; below: true }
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
