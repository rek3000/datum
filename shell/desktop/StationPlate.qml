import QtQuick
import "../theme"
import "../primitives"
import "../drawings"
import "../services"

// The station plate: where this station is and where the sun is, in micro-caps
// inside the corner-mark frame. Real data only: the place and its coordinates
// from Sun (the time zone's city, or the one set by hand), the sun's bearing
// and height from the same solar formula the desktop scene draws.
Item {
  id: root
  property bool floating: false
  readonly property bool day: Sun.ready && Sun.elev > 0
  readonly property string sunText: !Sun.ready ? "Sun --" : "Sun " + String(Math.round(Sun.azim)).padStart(3, "0") + "° " + Sun.dir
    + " · " + (Sun.elev >= 0 ? "+" : "\u2212") + Math.abs(Math.round(Sun.elev)) + "°"
  implicitWidth: col.width + 2 * 14
  implicitHeight: col.height + 2 * 12

  Rectangle {
    anchors.fill: parent
    color: root.floating ? Theme.glass : "transparent"
    radius: root.floating ? Theme.roundTile : 0
  }
  Corners { anchors.fill: parent; anchors.margins: 3; pitch: 4; color: Theme.inkMuted; opacity: 0.75 }

  Column {
    id: col
    x: 14; y: 12
    spacing: 5
    Micro { text: "Datum station"; tone: "ink" }
    Micro { visible: Sun.place !== ""; text: Sun.place + " · " + Sun.coord; tone: "muted" }
    Micro { text: root.sunText; tone: "ink"; dot: root.day; tint: Theme.signal }
    Micro { text: Time.tz + " · Up " + System.uptime; tone: "muted" }
  }
}
