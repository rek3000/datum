import QtQuick
import Quickshell.Services.Notifications
import "../theme"
import "../primitives"
import "../services"

// Ticket card (normal), red header (critical). Click to dismiss.
Rectangle {
  id: root
  required property var modelData
  readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
  readonly property string shownAt: Qt.formatTime(new Date(), "HH:mm")   // fixed when the ticket appears
  property int no: 0                  // log number, fixed when the ticket appears
  width: 340
  height: col.implicitHeight
  color: Theme.paperRaised
  border.width: Theme.hairline
  border.color: Theme.ink

  // Rise in under the bar: the panel motion (fade plus 8 px slide down).
  opacity: 0
  transform: Translate { id: rise; y: -Theme.slideOpen }
  Component.onCompleted: { no = Notifs.seq; inAnim.start(); }
  ParallelAnimation {
    id: inAnim
    Ease { target: root; property: "opacity"; to: 1 }
    Ease { target: rise; property: "y"; to: 0 }
  }

  Timer {   // critical stays until dismissed
    running: !root.critical
    interval: root.modelData.expireTimeout > 0 ? root.modelData.expireTimeout : 6000
    onTriggered: root.modelData.expire()
  }

  Column {
    id: col
    width: parent.width
    Rectangle {
      width: parent.width; height: 26
      color: root.critical ? Theme.signal : "transparent"
      Label { x: 10; height: parent.height; text: String(root.no).padStart(3, "0") + "  " + (root.modelData.appName || "notification"); tone: root.critical ? "onSignal" : "ink"; size: Theme.sizeCaption }
      Label { anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; text: root.shownAt; tone: root.critical ? "onSignal" : "muted"; size: Theme.sizeCaption }
      Rule { anchors.bottom: parent.bottom; width: parent.width }
    }
    Item {
      width: parent.width; height: body.implicitHeight + 20
      Column {
        id: body
        x: root.critical ? 16 : 10; y: 10; width: parent.width - x - 10; spacing: 4
        Text { width: parent.width; text: root.modelData.summary; color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Medium; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        Text { visible: text !== ""; width: parent.width; text: root.modelData.body; color: Theme.inkMuted; font.family: Theme.sans; font.pixelSize: Theme.sizeHint; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText }
      }
    }
    Row {
      visible: root.modelData.actions.length > 0
      width: parent.width
      Repeater {
        model: root.modelData.actions
        Rectangle {
          required property var modelData
          width: col.width / root.modelData.actions.length; height: 26
          color: hov.containsMouse ? Theme.ink : "transparent"
          border.width: Theme.hairline; border.color: Theme.ink
          Label { anchors.centerIn: parent; text: modelData.text; tone: hov.containsMouse ? "paper" : "ink"; size: Theme.sizeCaption }
          MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.invoke() }
        }
      }
    }
  }
  MouseArea { anchors.fill: col; z: -1; onClicked: root.modelData.dismiss() }
  // Critical: hazard stripes down the left edge, under the red header.
  Stripes { visible: root.critical; x: 1; y: 26; width: 6; height: root.height - 27; band: 3 }
}
