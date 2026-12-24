import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 001 TIME: the time, and the day and date under it.
Tile {
  index: "001"; title: "Time"; meta: Time.tz
  pad: 20
  Column {
    width: parent.width
    spacing: 8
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
    Label { text: Qt.formatDateTime(Time.now, "dddd d MMMM"); tone: "muted" }
  }
}
