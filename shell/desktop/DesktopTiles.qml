import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// The desktop widgets: the land picture and the now playing card above the
// display along the bottom (ClockTile). Used by Desktop.qml on the real
// desktop and, scaled, by the settings Preview, so the two cannot drift.
Column {
  id: root
  // Poll the stats and move (live:true), or hold still (live:false).
  property bool live: true
  // Motion (the level bars) needs a clear view: a tiled window stops it.
  property bool clear: true
  // On a wallpaper: rounded translucent tiles, no land, right aligned.
  property bool floating: false
  // The screen height, for the "no room for both" rule.
  property int windowHeight: 1080
  readonly property bool media: Settings.mediaWidget && Media.present && (windowHeight > 760 || width >= 1080)
  // How tall the display is; the OSD sits above it.
  readonly property real clockHeight: clock.height

  // The land stands on the display, beside the song.
  Item {
    readonly property bool land: !root.floating && Settings.sunWidget && Settings.clockWidget && root.windowHeight > 760
    width: root.width; height: Math.max(player.active ? player.height + Theme.gapS : 0, sky.active ? sky.height : 0)
    // Wallpaper mode: the widgets are right aligned, stacked from the bottom.
    anchors.right: root.floating ? parent.right : undefined
    Loader {
      id: player
      anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.gapS
      active: root.media; visible: active
      sourceComponent: MediaTile { width: Math.min(640, root.width); live: root.clear; floating: root.floating }
    }
    Loader {
      id: sky
      active: parent.land; visible: active
      anchors.right: parent.right; anchors.bottom: parent.bottom
      sourceComponent: Land { room: root.width - (player.active ? player.width + Theme.gapM : 0); song: root.media ? Media.title : "" }
    }
  }
  Loader {
    id: clock
    active: Settings.clockWidget || Settings.systemWidget; visible: active
    anchors.right: root.floating ? parent.right : undefined
    sourceComponent: ClockTile {
      width: root.floating ? Math.min(root.width, Settings.systemWidget ? 880 : 456)
                            : Settings.systemWidget ? root.width : Math.min(root.width, 456)
      clock: Settings.clockWidget; system: Settings.systemWidget
      sun: Settings.sunWidget && !root.floating
      live: root.live; floating: root.floating
    }
  }
}
