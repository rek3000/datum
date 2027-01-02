import QtQuick
import "../theme"
import "../primitives"
import "../services"
import "../drawings"

// Lock screen: the time in lit dots, and the password row. Real data only.
Rectangle {
  id: root
  required property var ctx
  property bool primary: true     // only the primary screen shows the password row
  color: Theme.paper

  readonly property int m: Math.round(width * 0.04)

  // The desktop picture, when Settings sets one (the wallpaper mode). The
  // scrim keeps the time and the password row readable over it.
  Image {
    visible: Settings.wallpaperMode
    anchors.fill: parent
    source: Settings.wallpaperMode ? Settings.wallpaper : ""
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize: Qt.size(root.width, root.height)
  }
  Rectangle {
    visible: Settings.wallpaperMode && Settings.scrim
    anchors.fill: parent
    color: Qt.alpha(Theme.scrim, 0.35)
  }
  Rectangle {
    visible: Settings.wallpaperMode && Settings.scrim
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: Math.max(420, root.height * 0.5)
    gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.scrim, 0) } GradientStop { position: 1; color: Qt.alpha(Theme.scrim, 0.6) } }
  }
  Rectangle {
    visible: Settings.wallpaperMode && Settings.scrim
    anchors { left: parent.left; right: parent.right; top: parent.top }
    height: Math.max(220, root.height * 0.22)
    gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.scrim, 0.6) } GradientStop { position: 1; color: Qt.alpha(Theme.scrim, 0) } }
  }

  // The station, on the line under the time.
  Land {
    visible: room > 300 && !Settings.wallpaperMode
    anchors.right: parent.right
    anchors.bottom: time.bottom; anchors.bottomMargin: Math.round(root.height * 0.06)
    pitch: Math.max(6, Math.round(root.width / 240))
    room: root.width - time.x - time.width - root.m
  }
  // The same place as on the desktop: the lower left.
  Column {
    id: time
    x: root.m; anchors.bottom: bottom.top; anchors.bottomMargin: Math.round(root.height * 0.05)
    Label { text: Qt.formatDateTime(Time.now, "dddd d MMMM") + (Time.ampm ? "  ·  " + Time.ampm : ""); size: 22; tone: "muted" }
    Digits {
      x: -Math.round(font.pixelSize * 0.04)
      text: Time.time
      value: Time.now.getHours() * 60 + Time.now.getMinutes()
      distance: 12
      font.family: Theme.dots; font.weight: Font.Black
      font.pixelSize: Math.round(Math.min(root.height * 0.36, root.width * 0.24)); font.letterSpacing: -3
    }
  }
  // The station frame: corner marks at the four corners of the screen, the
  // same module frame the cards carry.
  // Outside the content, near the screen edge: a sheet border, not a card.
  Corners { anchors.fill: parent; anchors.margins: Math.round(root.m * 0.4); pitch: 9; color: Theme.inkMuted; opacity: 0.5 }
  Row {
    x: root.m; y: root.m
    spacing: 40
    MetaBlock { caption: System.host; value: System.user }
    MetaBlock { caption: "On for"; value: System.uptime }
    MetaBlock { visible: Power.present; caption: Power.charging ? "Charging" : "Battery"; value: Power.percent + " %" }
  }

  Item {
    id: bottom
    visible: root.primary
    x: root.m; width: root.width - 2 * root.m; height: 84
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.m * 0.6
    Row {
      y: 8; spacing: 24
      Label { text: "Password"; size: Theme.sizeRow; strong: true; anchors.verticalCenter: parent.verticalCenter }
      // One ink block per typed character, then a blinking cursor,
      // like a terminal prompt. The count is shown as a number too.
      Row {
        id: blocks
        readonly property int n: root.ctx.password.length
        readonly property int shown: Math.min(n, 24)
        spacing: 3; anchors.verticalCenter: parent.verticalCenter
        Repeater {
          model: blocks.shown
          Rectangle { width: 10; height: 18; color: Theme.ink }
        }
        Rectangle {   // cursor
          width: 10; height: 18
          color: Theme.ink
          visible: !root.ctx.busy
          SequentialAnimation on opacity {
            running: root.visible && blocks.n === 0; loops: Animation.Infinite
            NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: Theme.durBlink }
            NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: Theme.durBlink }
          }
          opacity: 1
        }
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: blocks.n === 0 ? "" : String(blocks.n) + (blocks.n > blocks.shown ? " · +" + (blocks.n - blocks.shown) : "")
        tone: "muted"; size: Theme.sizeRow
      }
      Label { text: root.ctx.status; size: Theme.sizeRow; tone: root.ctx.failed ? "signal" : "muted"; anchors.verticalCenter: parent.verticalCenter }
    }
    KeyLegend { y: 64; pairs: [["Unlock", "↵", () => root.ctx.submit()], ["Clear", "Esc", () => { if (!root.ctx.busy) root.ctx.password = ""; }]] }
  }
}
