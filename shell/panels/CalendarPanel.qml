import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Month grid with ISO week numbers. Today is an inverse cell. Wheel or the
// arrows change the month; clicking the header returns to today.
// Below it: notification history and the do-not-disturb switch.
Panel {
  id: root
  title: "Calendar"
  panelWidth: 300
  property int offset: 0                // months from the current one
  onVisibleChanged: if (visible) offset = 0
  keyMap: [["Month", "◀ ▶"], ["Today", "T"]]
  onKey: (e) => {
    if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) offset -= 1;
    else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) offset += 1;
    else if (e.key === Qt.Key_T || e.key === Qt.Key_Home) offset = 0;
    else return;
    e.accepted = true;
  }

  readonly property date today: Time.now
  readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
  readonly property int lead: (first.getDay() + 6) % 7          // Monday first
  readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
  right: "Week " + isoWeek(today)

  function isoWeek(d) {
    const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
    t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
    return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
  }

  Column {
    id: calCol
    width: parent.width
    spacing: 8
    Item {
      width: parent.width; height: 18
      Label { text: "◀"; tone: "muted"; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.offset-- } }
      Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(root.first, "MMMM yyyy"); strong: true
        MouseArea { anchors.fill: parent; onClicked: root.offset = 0 }
      }
      Label { anchors.right: parent.right; text: "▶"; tone: "muted"; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.offset++ } }
    }
    Grid {
      id: grid
      columns: 7
      width: parent.width
      readonly property real cw: width / 7
      Repeater {
        model: ["M", "T", "W", "T", "F", "S", "S"]
        Label { required property string modelData; width: grid.cw; height: 20; horizontalAlignment: Text.AlignHCenter; text: modelData; tone: "muted" }
      }
      Repeater {
        model: root.lead + root.days
        Item {
          required property int index
          readonly property int day: index - root.lead + 1
          readonly property bool isToday: root.offset === 0 && day === root.today.getDate()
          readonly property bool past: root.offset < 0 || root.offset === 0 && day < root.today.getDate()
          width: grid.cw; height: 26
          Cell {
            visible: day > 0
            anchors.centerIn: parent
            width: grid.cw - 4; height: 22
            interactive: false
            text: String(day).padStart(2, "0")
            kind: isToday ? "inverse" : past ? "empty" : "occupied"
          }
        }
      }
    }
  }
  // ---- notifications ----
  Column {
    y: calCol.height + 14
    width: parent.width
    spacing: 6
    Rule { width: parent.width }
    Item {
      width: parent.width; height: 22
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Log" }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Label {
          anchors.verticalCenter: parent.verticalCenter
          visible: Notifs.history.length > 0
          text: "Clear"; tone: "muted"; size: Theme.sizeCaption
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearHistory() }
        }
        Label { anchors.verticalCenter: parent.verticalCenter; text: Notifs.autoReason ? "DND · auto: " + Notifs.autoReason : "DND"; tone: "muted"; size: Theme.sizeCaption }
        Cell {
          width: 34; height: 18
          text: Notifs.dnd ? "ON" : "OFF"
          kind: Notifs.dnd ? "inverse" : "outline"
          onClicked: Notifs.dnd = !Notifs.dnd
        }
      }
    }
    Label {
      visible: Notifs.history.length === 0
      text: "Nothing yet"; tone: "faint"; size: Theme.sizeCaption
    }
    // The day's log: one line per entry, number, time, source, what happened.
    // System events (power, network, profile) are muted; notifications ink.
    Repeater {
      model: Notifs.history.slice(0, 8)
      Item {
        required property var modelData
        width: parent.width; height: 16
        Label { text: String(modelData.no ?? 0).padStart(3, "0"); size: Theme.sizeCaption; tone: "faint" }
        Label { x: 30; text: Qt.formatTime(modelData.time, "HH:mm"); size: Theme.sizeCaption; tone: "muted" }
        Label { x: 70; width: 62; elide: Text.ElideRight; text: modelData.app; size: Theme.sizeCaption; tone: modelData.critical ? "signal" : "muted" }
        Text {
          x: 138; width: parent.width - 138; elide: Text.ElideRight
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.summary
          color: modelData.system ? Theme.inkMuted : Theme.ink
          font.family: Theme.sans; font.pixelSize: Theme.sizeHint
          renderType: Text.NativeRendering
        }
      }
    }
    Label {
      visible: Notifs.history.length > 8
      text: "+" + (Notifs.history.length - 8) + " older"; tone: "faint"; size: Theme.sizeCaption
    }
  }

  MouseArea {
    parent: root.contentItem
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: (w) => root.offset += w.angleDelta.y > 0 ? -1 : 1
  }
}
