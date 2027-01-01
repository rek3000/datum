import QtQuick
import "art.js" as Art

// A speaker in dots, with up to three sound arcs for the level (link color).
// Muted draws a cross instead of arcs.
Dots {
  property int level: 0              // 0..100
  property bool muted: false
  pitch: 3.2
  rows: Art.speaker(level, muted)
}
