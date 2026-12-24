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
    x: root.m; y: root.m * 0.7; width: root.width - 2 * root.m; height: 22
    Label { text: System.host; anchors.left: parent.left }
    Label { text: System.user; anchors.horizontalCenter: parent.horizontalCenter; x: parent.width * 0.25 }
    Label { text: "LOCKED"; anchors.right: parent.right; tone: "signal"; strong: true }
    Rule { anchors.bottom: parent.bottom; width: parent.width }
  }

  Row {
    x: root.m; anchors.top: top.bottom; anchors.topMargin: 14
    spacing: root.width * 0.09
    MetaBlock { caption: "Date"; value: Time.day + " " + Qt.formatDateTime(Time.now, "dd MMM yyyy") }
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
      model: [Time.time.slice(0, 2), Time.time.slice(3, 5)]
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
    x: root.m; width: root.width - 2 * root.m; height: 76
    anchors.bottom: parent.bottom; anchors.bottomMargin: root.m * 0.6
    Rule { width: parent.width; weight: Theme.sectionRule }
    Row {
      y: 18; spacing: 40
      Label { text: "Password  ▶"; strong: true; anchors.verticalCenter: parent.verticalCenter }
      Row {
        spacing: 3; anchors.verticalCenter: parent.verticalCenter
        Repeater {
          model: Math.max(root.ctx.password.length, 1)
          Rectangle {
            required property int index
            width: 9; height: 14
            readonly property bool caret: index === root.ctx.password.length - 1 || root.ctx.password.length === 0
            color: root.ctx.password.length === 0 ? "transparent" : caret ? Theme.signal : Theme.ink
            border.width: root.ctx.password.length === 0 ? 1 : 0; border.color: Theme.inkMuted
          }
        }
      }
      Label { text: root.ctx.status; tone: root.ctx.failed ? "signal" : "muted"; anchors.verticalCenter: parent.verticalCenter }
    }
    Rule { y: 50; width: parent.width; faint: true }
    KeyLegend { y: 60; pairs: [["Unlock", "↵"], ["Clear", "Esc"]] }
  }
}
