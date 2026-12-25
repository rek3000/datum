import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 001 TODAY: the time, the date, and under a rule the sun line (sunrise,
// sunset, daylight left) and one line of system values. The system line polls
// only while live. On Mondays the header carries the week number.
Tile {
  id: root
  property bool live: true
  property bool system: true
  property bool sun: true
  readonly property bool polling: live && system
  onPollingChanged: Stats.active = polling
  Component.onCompleted: Stats.active = polling
  Component.onDestruction: Stats.active = false
  index: "001"; title: Qt.formatDateTime(Time.now, "dddd d MMMM") + (Time.now.getDay() === 1 ? "  ·  Week " + Time.week : ""); meta: Time.tz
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
    Rule { visible: root.system || sunLine.visible; width: parent.width }
    // Daylight left counts down until sunset, then the line shows tomorrow's
    // sunrise is next. Place: the time zone's city.
    Label {
      id: sunLine
      visible: root.sun && Sun.ready && Sun.rise >= 0
      readonly property int nowMin: Time.now.getHours() * 60 + Time.now.getMinutes()
      readonly property int remain: Sun.set - nowMin
      text: "Sunrise " + Sun.hm(Sun.rise) + "   Sunset " + Sun.hm(Sun.set) + "   "
          + (nowMin < Sun.rise ? "Dark" : remain > 0 ? "Light " + Math.floor(remain / 60) + " h " + String(remain % 60).padStart(2, "0") : "Dark") + "   " + Sun.place
      tone: "muted"
    }
    Label {
      visible: root.system
      text: "CPU " + Stats.cpu + " %   Memory " + Stats.mem + " %   Disk " + Stats.disk + " %   " + Stats.temp + " °C"
      tone: "muted"
    }
  }
}
