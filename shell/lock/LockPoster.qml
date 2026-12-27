import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Poster lock layout (mockups/components/06-lock, variant A). Real data only.
Rectangle {
  id: root
  required property var ctx
  property bool primary: true     // only the primary screen shows the password row
  color: Theme.paper

  readonly property int m: Math.round(width * 0.04)

  // Top meta row
  Item {
    id: top
    x: root.m; y: root.m * 0.7; width: root.width - 2 * root.m; height: 26
    Label { text: System.host; size: Theme.sizeBody; anchors.left: parent.left }
    Label { text: System.user; size: Theme.sizeBody; anchors.horizontalCenter: parent.horizontalCenter; x: parent.width * 0.25 }
    Label { text: "LOCKED"; size: Theme.sizeBody; anchors.right: parent.right; tone: "signal"; strong: true }
    Rule { anchors.bottom: parent.bottom; width: parent.width }
  }

  Row {
    x: root.m; anchors.top: top.bottom; anchors.topMargin: 14
    spacing: root.width * 0.09
    MetaBlock { caption: "Date"; value: Time.day + " " + Qt.formatDateTime(Time.now, "dd MMM yyyy") + (Time.ampm ? " · " + Time.ampm : "") }
    MetaBlock { caption: "Uptime"; value: System.uptime }
    MetaBlock { visible: Power.present; caption: "Battery"; value: Power.percent + "%" + (Power.charging ? " · charging" : "") }
  }

  // Big numerals, hour over minute, right aligned
  Column {
    anchors.right: parent.right; anchors.rightMargin: root.m
    anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -root.height * 0.02
    // Text boxes include ascender and descender space; pull the rows together
    // so hour and minute stack about one stroke apart, as in the mockup.
    spacing: -root.height * 0.34 * 0.42
    Repeater {
      model: Time.time.split(":")
      Text {
        required property string modelData
        anchors.right: parent.right
        text: modelData
        color: Theme.ink
        font.family: Theme.sans; font.weight: Font.Medium
        font.pixelSize: root.height * 0.34; font.letterSpacing: -root.height * 0.34 * 0.05
        renderType: Text.NativeRendering
      }
    }
  }

  // Password row
  Item {
    id: bottom
    visible: root.primary
    x: root.m; width: root.width - 2 * root.m; height: 84
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.m * 0.6
    Rule { width: parent.width; weight: Theme.sectionRule }
    Row {
      y: 18; spacing: 40
      Label { text: "Password  ▶"; size: Theme.sizeRow; strong: true; anchors.verticalCenter: parent.verticalCenter }
      // One ink block per typed character, then a blinking signal cursor,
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
          color: Theme.signal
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
        text: blocks.n === 0 ? "" : String(blocks.n).padStart(2, "0") + (blocks.n > blocks.shown ? " · +" + (blocks.n - blocks.shown) : "")
        tone: "muted"; size: Theme.sizeRow
      }
      Label { text: root.ctx.status; size: Theme.sizeRow; tone: root.ctx.failed ? "signal" : "muted"; anchors.verticalCenter: parent.verticalCenter }
    }
    Rule { y: 54; width: parent.width; faint: true }
    KeyLegend { y: 64; pairs: [["Unlock", "↵", () => root.ctx.submit()], ["Clear", "Esc", () => { if (!root.ctx.busy) root.ctx.password = ""; }]] }
  }
}
