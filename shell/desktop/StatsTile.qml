import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 002 SYSTEM: four readouts on a 2 x 2 grid. Polls only while live.
Tile {
  property bool live: true
  onLiveChanged: Stats.active = live
  Component.onCompleted: Stats.active = live
  index: "002"; title: "System"
  Grid {
    width: parent.width
    columns: 2; rowSpacing: 18
    BigReadout { width: parent.width / 2; key: "CPU"; value: Stats.cpu; unit: "%" }
    BigReadout { width: parent.width / 2; key: "Memory"; value: Stats.mem; unit: "%" }
    BigReadout { width: parent.width / 2; key: "Disk"; value: Stats.disk; unit: "%" }
    BigReadout { width: parent.width / 2; key: "Temp"; value: Stats.temp; unit: "°C" }
  }
}
