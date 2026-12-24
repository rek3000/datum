import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Clock: caption row, big Geist numerals, three meta captions.
Column {
  width: 460
  spacing: 0
  Item { width: parent.width; height: 18
    Label { text: "Time"; tone: "muted" }
    Label { anchors.right: parent.right; text: Time.tz; tone: "muted" }
  }
  Item { width: 1; height: 10 }
  Rule { width: parent.width }
  Text {
    text: Time.time
    color: Theme.ink
    font.family: Theme.sans; font.weight: Font.Medium
    font.pixelSize: 150; font.letterSpacing: -150 * 0.045
    topPadding: 4; bottomPadding: 0
    height: 150 * 0.98
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
  }
  Rule { width: parent.width }
  Item { width: 1; height: 10 }
  Row {
    width: parent.width
    MetaBlock { width: parent.width / 3; caption: "Day"; value: Qt.formatDateTime(Time.now, "dddd") }
    MetaBlock { width: parent.width / 3; caption: "Date"; value: Qt.formatDateTime(Time.now, "dd MMM yyyy") }
    MetaBlock { width: parent.width / 3; caption: "Uptime"; value: System.uptime }
  }
}
