import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 001 TODAY: the time, the date, and one line of system values under a rule.
// The system line polls only while live.
Tile {
  id: root
  property bool live: true
  property bool system: true
  readonly property bool polling: live && system
  onPollingChanged: Stats.active = polling
  Component.onCompleted: Stats.active = polling
  Component.onDestruction: Stats.active = false
  index: "001"; title: Qt.formatDateTime(Time.now, "dddd d MMMM"); meta: Time.tz
  pad: 20
  Column {
    width: parent.width
    spacing: 12
    Text {
      text: Time.time
      color: Theme.ink
      // Each new minute lands with the settle tick.
      transform: Settle { value: Time.now.getHours() * 60 + Time.now.getMinutes(); distance: 10 }
      font.family: Theme.display; font.weight: Font.Medium
      font.pixelSize: 150; font.letterSpacing: -150 * (Theme.display === Theme.sans ? 0.045 : 0.06)
      font.features: { "tnum": 1 }
      height: 150 * 0.9
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
    }
    Rule { visible: root.system; width: parent.width }
    Label {
      visible: root.system
      text: "CPU " + Stats.cpu + " %   Memory " + Stats.mem + " %   Disk " + Stats.disk + " %   " + Stats.temp + " °C"
      tone: "muted"
    }
  }
}
