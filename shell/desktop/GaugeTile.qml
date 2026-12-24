import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 002 SYSTEM: CPU and temperature on round gauges. Polls only while live.
Tile {
  id: root
  property bool live: true
  onLiveChanged: Stats.active = live
  Component.onCompleted: Stats.active = live
  index: "002"; title: "System"; meta: Stats.kernel; pad: 12
  Row {
    width: parent.width
    Item { width: parent.width / 2; height: 200; Gauge { anchors.centerIn: parent; value: Stats.cpu; caption: "CPU %" } }
    Item { width: parent.width / 2; height: 200; Gauge { anchors.centerIn: parent; value: Stats.temp; caption: "Temp °C" } }
  }
}
