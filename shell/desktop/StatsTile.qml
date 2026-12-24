import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 003 MEMORY AND DISK: four big readouts on a 2 x 2 grid.
Tile {
  index: "003"; title: "Memory and disk"; meta: Stats.cores ? Stats.cores + " cores" : ""
  Grid {
    width: parent.width
    columns: 2; rowSpacing: 18
    BigReadout { width: parent.width / 2; key: "CPU"; value: Stats.cpu; unit: "%" }
    BigReadout { width: parent.width / 2; key: "Mem"; value: Stats.mem; unit: "%" }
    BigReadout { width: parent.width / 2; key: "Disk /"; value: Stats.disk; unit: Stats.diskUsed ? "% · " + Stats.diskUsed + " / " + Stats.diskSize : "%" }
    BigReadout { width: parent.width / 2; key: "Load"; value: Stats.load; unit: "1 min" }
  }
}
