import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 001 TIME: the hero tile, the only one with crop marks.
Tile {
  index: "001"; title: "Time"; meta: Time.tz
  crop: true; pad: 20
  Column {
    width: parent.width
    Text {
      text: Time.time
      color: Theme.ink
      font.family: Theme.display; font.weight: Font.Medium
      font.pixelSize: 150; font.letterSpacing: -150 * (Theme.display === Theme.sans ? 0.045 : 0.06)
      font.features: { "tnum": 1 }
      height: 150 * 0.9
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
    }
    Item { width: 1; height: 16 }
    Rule { width: parent.width }
    Item { width: 1; height: 10 }
    Row {
      width: parent.width
      MetaBlock { width: parent.width / 3; caption: "Day"; value: Qt.formatDateTime(Time.now, "dddd") }
      MetaBlock { width: parent.width / 3; caption: "Date"; value: Qt.formatDateTime(Time.now, "dd MMM yyyy") }
      MetaBlock { width: parent.width / 3; caption: "Uptime"; value: System.uptime }
    }
  }
}
