import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// 001 TODAY: the time, the date, and under a rule four system figures and
// the day drawn as the sun's path. The system line polls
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
  index: "001"; title: Qt.formatDateTime(Time.now, "dddd d MMMM") + (Time.now.getDay() === 1 ? "  ·  Week " + Time.week : ""); meta: Time.tz + (Time.ampm ? "  ·  " + Time.ampm : "")
  pad: 13                                 // lines up with the title
  Column {
    width: parent.width
    spacing: 12
    // Each new minute lands with the settle tick, on the digits that change.
    // The figure is 150 px, or less when the tile is too narrow for the font.
    TextMetrics { id: clockSize; text: "00:00"; font.family: Theme.display; font.weight: Theme.figureWeight; font.pixelSize: 150; font.letterSpacing: clockDigits.tight * 150 }
    Item {
      width: clockDigits.width; height: clockDigits.px * 0.9
      Digits {
        id: clockDigits
        readonly property real tight: Theme.display === "Geist" ? -0.045 : -0.06
        readonly property int px: Math.min(150, Math.floor(150 * root.body.width / Math.max(1, clockSize.advanceWidth)))
        anchors.verticalCenter: parent.verticalCenter
        // Minutes since midnight set the direction (09:59 to 10:00 moves up).
        text: Time.time
        value: Time.now.getHours() * 60 + Time.now.getMinutes()
        distance: 10
        color: Theme.ink
        font.family: Theme.display; font.weight: Theme.figureWeight
        font.pixelSize: px; font.letterSpacing: px * tight
        font.features: { "tnum": 1 }
      }
    }
    Rule { visible: root.system || sunBlock.visible; width: parent.width }
    // System: four figures, each with its channel color and a small scale.
    Row {
      visible: root.system
      spacing: 0
      Repeater {
        model: [
          { k: "CPU", v: Stats.cpu, u: "%", c: Theme.compute },
          { k: "Memory", v: Stats.mem, u: "%", c: Theme.store },
          { k: "Disk", v: Stats.disk, u: "%", c: Theme.store },
          { k: "Temp", v: Stats.temp, u: "°C", c: Theme.compute, from: 20, limit: Stats.tempLimit },
        ].filter((f) => f.k !== "Temp" || Stats.tempPath !== "")
        Column {
          required property var modelData
          width: (root.body.width + 24) / 4
          spacing: 6
          // The limit of the temperature is a line on its scale, 20 to 120 °C.
          readonly property int from: modelData.from ?? 0
          Figure {
            id: fig
            caption: modelData.k; value: modelData.v; unit: modelData.u; channel: modelData.c; size: 40
            critical: modelData.k === "Temp" && Stats.hot
          }
          TickScale { width: parent.width - 24; height: 10; divisions: 20; value: modelData.v - parent.from; mark: modelData.limit ? modelData.limit - parent.from : -1; tint: modelData.c
            Label { visible: !!modelData.limit; anchors.right: parent.right; y: -fig.height - 6; text: "Max " + modelData.limit; tone: "muted"; size: Theme.sizeCaption }
          }
        }
      }
    }
    // The day: sun path from sunrise to sunset, and where the sun is now.
    // Light left counts down until sunset. Place: the time zone's city.
    Column {
      id: sunBlock
      visible: root.sun && Sun.ready && Sun.rise >= 0
      width: parent.width
      spacing: 4
      readonly property int nowMin: Time.now.getHours() * 60 + Time.now.getMinutes()
      readonly property int remain: Sun.set - nowMin
      Label {
        text: (sunBlock.nowMin < Sun.rise ? "Dark" : sunBlock.remain > 0 ? "Light left " + Math.floor(sunBlock.remain / 60) + " h " + String(sunBlock.remain % 60).padStart(2, "0") : "Dark") + "   " + Sun.place
        tone: "muted"
      }
      SunArc {
        width: parent.width; height: 56
        rise: Sun.rise; set: Sun.set; now: sunBlock.nowMin
        riseText: "Sunrise " + Sun.hm(Sun.rise); setText: "Sunset " + Sun.hm(Sun.set)
      }
    }
  }
}
