import QtQuick
import "../theme"
import "../primitives"
import "../services"

// 006 MONTH: every day of this month in one strip. Today is the one red fill
// on the desktop; past days are muted.
Tile {
  id: root
  index: "006"
  title: Qt.formatDateTime(Time.now, "MMMM yyyy")
  meta: "Week " + weekNumber(Time.now)
  pad: 14
  readonly property int year: Time.now.getFullYear()
  readonly property int month: Time.now.getMonth()
  readonly property int today: Time.now.getDate()
  readonly property int days: new Date(year, month + 1, 0).getDate()
  function weekNumber(d) {   // ISO 8601
    const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
    const day = t.getUTCDay() || 7;
    t.setUTCDate(t.getUTCDate() + 4 - day);
    const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
    return Math.ceil(((t - y0) / 86400000 + 1) / 7);
  }
  Row {
    id: strip
    width: parent.width
    readonly property real cell: width / root.days
    Repeater {
      model: root.days
      Column {
        required property int index
        readonly property int d: index + 1
        readonly property bool isToday: d === root.today
        width: strip.cell
        spacing: 6
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "MTWTFSS"[(new Date(root.year, root.month, parent.d).getDay() + 6) % 7]
          tone: "muted"; size: Theme.sizeCaption
        }
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          width: Math.min(28, strip.cell - 4); height: 28
          color: parent.isToday ? Theme.signal : "transparent"
          border.width: !parent.isToday && parent.d > root.today ? 1 : 0
          border.color: Theme.inkFaint
          Label {
            anchors.centerIn: parent
            text: String(parent.parent.d).padStart(2, "0")
            tone: parent.parent.isToday ? "onSignal" : parent.parent.d < root.today ? "muted" : "ink"
          }
        }
      }
    }
  }
}
