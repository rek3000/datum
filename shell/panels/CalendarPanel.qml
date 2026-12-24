import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Month grid with ISO week numbers. Today is an inverse cell. Wheel or the
// arrows change the month; clicking the header returns to today.
Panel {
  id: root
  title: "Calendar"
  panelWidth: 300
  property int offset: 0                // months from the current one
  onVisibleChanged: if (visible) offset = 0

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
  MouseArea {
    parent: root.contentItem
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: (w) => root.offset += w.angleDelta.y > 0 ? -1 : 1
  }
}
