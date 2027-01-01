import QtQuick
import "../services"
import "art.js" as Art

// The station on its hill, with the real sky: the sun goes from left to right
// between sunrise and sunset, and the moon (in its real phase) through the
// night. The hills are new every day. The song that plays has a cairn there.
Dots {
  id: root
  property real room: 600              // the width to fill
  property int lines: 34
  property string song: ""
  readonly property int across: Math.floor(room * k / cell)
  readonly property int now: Time.now.getHours() * 60 + Time.now.getMinutes()
  readonly property int rise: Sun.rise >= 0 ? Sun.rise : 360
  readonly property int set: Sun.rise >= 0 ? Sun.set : 1080
  readonly property bool night: now < rise || now >= set
  // Whole steps, so a minute that moves nothing draws nothing.
  readonly property int step: Math.round(across * (night ? (now - set + 1440) % 1440 / Math.max(1, 1440 - set + rise) : (now - rise) / Math.max(1, set - rise)))
  readonly property string day: Qt.formatDate(Time.now, "yyyy-MM-dd")
  readonly property real phase: { day; return Art.phase(new Date()); }
  rows: across > 40 ? Art.land(across, lines, day, step / across, night, phase, song) : []
}
