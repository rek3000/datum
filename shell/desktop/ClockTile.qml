import QtQuick
import "../theme"
import "../primitives"
import "../drawings"
import "../services"

// The display along the bottom of the desktop: the date, the time in lit dots
// and the daylight on the left, four system values on the right. Each value
// has its own drawing. On a narrow screen the values go under the time.
// The values are read only while live.
Tile {
  id: root
  property bool live: true
  property bool clock: true
  property bool system: true
  property bool sun: true
  readonly property bool polling: live && system
  onPollingChanged: Stats.active = polling
  Component.onCompleted: Stats.active = polling
  Component.onDestruction: Stats.active = false
  pad: Theme.gapL
  readonly property bool wide: !clock || !system || width >= 1080
  readonly property real gap: 36
  readonly property int nowMin: Time.now.getHours() * 60 + Time.now.getMinutes()
  readonly property int remain: Sun.set - nowMin
  readonly property bool day: nowMin >= Sun.rise && remain > 0

  Item {
    width: parent.width
    height: root.wide ? Math.max(today.visible ? today.height : 0, facts.visible ? facts.height : 0) : today.height + 28 + facts.height

    Column {
      id: today
      visible: root.clock
      width: 408
      Item {
        width: parent.width; height: 24
        Label { text: Qt.formatDateTime(Time.now, "dddd d MMMM"); size: Theme.sizeRow; tone: "muted" }
        Label { anchors.right: parent.right; visible: Time.ampm !== ""; text: Time.ampm; size: Theme.sizeRow; tone: "muted" }
      }
      // Each new minute moves only the digits that change.
      Digits {
        x: -6
        text: Time.time
        value: root.nowMin            // the direction: 09:59 to 10:00 moves up
        distance: 10; glow: true
        font.family: Theme.dots; font.weight: Font.Black
        font.pixelSize: 148; font.letterSpacing: -2
      }
      // Daylight, from sunrise to sunset.
      Column {
        visible: root.sun && Sun.ready && Sun.rise >= 0
        width: parent.width; spacing: 8
        Meter { width: parent.width; height: 6; divisions: 40; value: root.nowMin < Sun.rise ? 0 : 100 * (root.nowMin - Sun.rise) / Math.max(1, Sun.set - Sun.rise) }
        Item {
          width: parent.width; height: 18
          Label { text: "Sunrise " + Sun.hm(Sun.rise); tone: "muted" }
          Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.day ? Math.floor(root.remain / 60) + " h " + String(root.remain % 60).padStart(2, "0") + " of light left" : "Dark" }
          Label { anchors.right: parent.right; text: "Sunset " + Sun.hm(Sun.set); tone: "muted" }
        }
      }
      MouseArea { parent: today.parent; width: today.width; height: today.height; cursorShape: Qt.PointingHandCursor; onClicked: Ui.openPanel("calendar") }
    }

    Row {
      id: facts
      visible: root.system
      readonly property real from: root.wide && root.clock ? today.width + root.gap + 12 : 0
      readonly property int count: Stats.tempPath !== "" ? 4 : 3
      readonly property real each: (parent.width - from - (count - 1) * root.gap) / count
      x: from; y: root.wide ? 0 : today.height + 28
      spacing: root.gap
      component Fact: Column {
        property alias figure: fig
        property alias name: fig.caption
        property alias value: fig.value
        property alias unit: fig.unit
        property alias channel: fig.channel
        width: facts.each
        Figure { id: fig; unit: "%"; bottomPadding: 14 }
      }
      Fact {
        name: "Processor"; value: Stats.cpu; channel: Theme.compute
        Levels { width: parent.width; height: 72; columns: Math.round(width / 11); values: Stats.cpuPast }
      }
      Fact {
        name: "Memory"; value: Stats.mem; channel: Theme.store
        Meter { width: parent.width; height: 22; value: Stats.mem; tint: Theme.store }
      }
      Fact {
        name: "Disk"; value: Stats.disk; channel: Theme.store
        Meter { width: parent.width; height: 22; value: Stats.disk; tint: Theme.store }
      }
      // 20 to 120 °C, with a line at the limit.
      Fact {
        visible: Stats.tempPath !== ""
        name: "Temperature"; value: Stats.temp; unit: "°C"; channel: Theme.compute
        figure.critical: Stats.hot
        Meter { width: parent.width; height: 22; value: Stats.temp - 20; mark: Stats.tempLimit - 20; tint: Stats.hot ? Theme.signal : Theme.compute }
        Label { topPadding: 12; text: "Limit " + Stats.tempLimit; tone: "muted" }
      }
    }
  }
}
