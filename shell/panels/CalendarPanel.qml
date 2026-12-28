import QtQuick
import Quickshell
import "../theme"
import "../primitives"
import "../services"

// Calendar. Top: today as a hero figure, and the year as twelve month
// bars filled up to today. Then the month grid with ISO week numbers;
// days of the next and previous months fill the gaps, faint. Today is an
// inverse cell; the selected day has an outline, and the line under the
// grid gives its distance from today and its daylight (sunrise, sunset,
// length) when a location is set. Below: the day's log and do not disturb.
Panel {
  id: root
  title: "Calendar"
  keyMap: [["Day", ["◀", "▶"], (i) => move(i ? 1 : -1)], ["Today", "T", () => sel = dayOf(today)],
           ["Week", ["▲", "▼"], (i) => move(i ? 7 : -7)], ["Month", ["PgUp", "PgDn"], (i) => month(i ? 1 : -1)]]
  onKey: (e) => {
    if (e.key === Qt.Key_Left) move(-1);
    else if (e.key === Qt.Key_Right) move(1);
    else if (e.key === Qt.Key_Up) move(-7);
    else if (e.key === Qt.Key_Down) move(7);
    else if (e.key === Qt.Key_PageUp) month(-1);
    else if (e.key === Qt.Key_PageDown) month(1);
    else if (e.key === Qt.Key_T || e.key === Qt.Key_Home) sel = dayOf(today);
    else return;
    e.accepted = true;
  }

  readonly property date today: Time.now
  property date sel: dayOf(new Date())
  onVisibleChanged: if (visible) { sel = dayOf(today); openNo = -1; page = 0; }
  property int openNo: -1               // log number of the entry shown in full
  property int page: 0                  // log page
  // Pixels left for log entries under the bar, so the card stays on the screen:
  // five entries a page, fewer when space is short. An open entry shows alone.
  readonly property real room: (root.screen?.height ?? 864) - Theme.barTop - Theme.gapS - calCol.height - (legend ? 178 : 146)
  readonly property int perPage: Math.max(1, Math.min(5, Math.floor(room / 52)))
  readonly property int pages: Math.max(1, Math.ceil(Notifs.history.length / perPage))
  onPagesChanged: page = Math.min(page, pages - 1)
  readonly property date first: new Date(sel.getFullYear(), sel.getMonth(), 1)
  // Week start and week numbers follow Settings > Time and place.
  readonly property int lead: (first.getDay() - Time.weekStart + 7) % 7
  readonly property bool wkOn: Time.weekNumbers
  readonly property int cols: wkOn ? 8 : 7
  readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
  readonly property int weeks: Math.ceil((lead + days) / 7)

  function dayOf(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
  function same(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }
  function move(n) { sel = new Date(sel.getFullYear(), sel.getMonth(), sel.getDate() + n); }
  // Same day in another month, clamped to its length (31 Jan + 1 = 28 Feb).
  function month(n) {
    const last = new Date(sel.getFullYear(), sel.getMonth() + n + 1, 0).getDate();
    sel = new Date(sel.getFullYear(), sel.getMonth() + n, Math.min(sel.getDate(), last));
  }
  function isoWeek(d) {
    const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
    t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
    return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
  }
  readonly property int yearDays: new Date(today.getFullYear(), 1, 29).getDate() === 29 ? 366 : 365
  readonly property int dayOfYear: Math.round((dayOf(today) - new Date(today.getFullYear(), 0, 1)) / 86400000) + 1
  // Days from today to the selected day (whole local days, DST-safe).
  readonly property int delta: Math.round((sel - dayOf(today)) / 86400000)
  readonly property string deltaText: delta === 0 ? "Today" : delta === 1 ? "Tomorrow" : delta === -1 ? "Yesterday"
                                    : delta > 0 ? "In " + delta + " days" : -delta + " days ago"
  readonly property int rise: Sun.ready ? Math.round(Sun.event(sel, true)) : -1
  readonly property int set: Sun.ready ? Math.round(Sun.event(sel, false)) : -1

  Column {
    id: calCol
    width: parent.width
    spacing: 0

    // ---- today ----
    Item {
      width: parent.width; height: hero.height
      Figure { id: hero; size: 44; caption: Qt.formatDate(root.today, "dddd"); value: Qt.formatDate(root.today, "dd") }
      Column {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
        spacing: 6
        Label { anchors.right: parent.right; text: "Week " + root.isoWeek(root.today) }
        Label { anchors.right: parent.right; text: "Day " + root.dayOfYear + " / " + root.yearDays; tone: "muted"; size: Theme.sizeCaption }
      }
    }
    Item { width: 1; height: 6 }
    // The year: one bar per month, width by its length, filled to today.
    Row {
      id: year
      width: parent.width; height: 24
      spacing: 2
      readonly property real unit: (width - 11 * spacing) / root.yearDays
      Repeater {
        model: 12
        Item {
          id: mo
          required property int index
          readonly property int len: new Date(root.today.getFullYear(), index + 1, 0).getDate()
          readonly property real fill: index < root.today.getMonth() ? 1 : index > root.today.getMonth() ? 0 : root.today.getDate() / len
          readonly property bool shown: index === root.sel.getMonth() && root.sel.getFullYear() === root.today.getFullYear()
          width: len * year.unit; height: parent.height
          Rectangle { width: parent.width; height: 4; color: Theme.inkFaint }
          Rectangle { width: parent.width * mo.fill; height: 4; color: Theme.ink }
          Label {
            y: 6; text: "JFMAMJJASOND"[mo.index]; size: Theme.sizeCaption
            tone: mo.shown ? "ink" : "muted"; strong: mo.shown
          }
          Tip { over: moHit; text: Qt.formatDate(new Date(root.today.getFullYear(), mo.index, 1), "MMMM") }
          MouseArea { id: moHit; anchors.fill: parent; anchors.topMargin: -4; cursorShape: Qt.PointingHandCursor; onPressed: Tips.dismiss(); onClicked: root.sel = new Date(root.today.getFullYear(), mo.index, mo.index === root.today.getMonth() ? root.today.getDate() : 1) }
        }
      }
    }
    Item { width: 1; height: 4 }
    Rule { width: parent.width }
    Item { width: 1; height: 8 }

    // ---- month ----
    Item {
      width: parent.width; height: 24
      Cell { width: 28; height: 24; hitPad: 2; text: "◀"; kind: "occupied"; tip: "Previous month"; tipKeys: ["PgUp"]; onClicked: root.month(-1) }
      Label {
        x: 36; anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDate(root.first, "MMMM yyyy"); strong: true
      }
      Row {
        anchors.right: parent.right
        spacing: 4
        Button { visible: !root.same(root.sel, root.today); height: 24; hitPad: 2; text: "TODAY"; onClicked: root.sel = root.dayOf(root.today) }
        Cell { width: 28; height: 24; hitPad: 2; text: "▶"; kind: "occupied"; tip: "Next month"; tipKeys: ["PgDn"]; onClicked: root.month(1) }
      }
    }
    Item { width: 1; height: 4 }
    Grid {
      id: grid
      columns: root.cols
      width: parent.width
      readonly property real wk: root.wkOn ? 30 : 0
      readonly property real cw: (width - wk) / 7
      Label { visible: root.wkOn; width: grid.wk; height: 18; text: "WK"; tone: "muted"; size: Theme.sizeCaption; verticalAlignment: Text.AlignVCenter }
      Repeater {
        // Sunday is day 0.
        model: [0, 1, 2, 3, 4, 5, 6].map((i) => (i + Time.weekStart) % 7)
        Label {
          required property int modelData
          width: grid.cw; height: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
          text: "SMTWTFS"[modelData]; tone: "muted"; size: Theme.sizeCaption
        }
      }
      Repeater {
        model: root.weeks * root.cols
        Item {
          id: slot
          required property int index
          // col 0 is the week number when shown; days are 1..7.
          readonly property int col: root.wkOn ? index % 8 : index % 7 + 1
          readonly property int row: Math.floor(index / root.cols)
          readonly property date date: new Date(root.first.getFullYear(), root.first.getMonth(), row * 7 + col - root.lead)
          readonly property bool inMonth: date.getMonth() === root.first.getMonth()
          readonly property bool isToday: root.same(date, root.today)
          readonly property bool isSel: root.same(date, root.sel)
          width: col === 0 ? grid.wk : grid.cw; height: 24
          // Week number, from the row's Monday.
          Label {
            visible: slot.col === 0
            anchors.verticalCenter: parent.verticalCenter
            // ISO week of the row's Monday (the second cell when Sunday starts).
            text: String(root.isoWeek(new Date(root.first.getFullYear(), root.first.getMonth(), slot.row * 7 + 1 - root.lead + (Time.weekStart === 0 ? 1 : 0)))).padStart(2, "0")
            tone: "muted"; size: Theme.sizeCaption
          }
          Cell {
            visible: slot.col > 0
            anchors.centerIn: parent
            width: grid.cw - 4; height: 20; hitPad: 2
            text: String(slot.date.getDate()).padStart(2, "0")
            kind: slot.isToday ? "inverse" : slot.isSel ? "outline" : slot.inMonth ? "occupied" : "empty"
            onClicked: root.sel = slot.date
          }
        }
      }
    }
    Item { width: 1; height: 4 }
    // The selected day: date and distance left, daylight right.
    Item {
      width: parent.width; height: 20
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: root.delta === 0 ? root.deltaText : Qt.formatDate(root.sel, "ddd dd.MM") + "  ·  " + root.deltaText; caps: false
      }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        visible: root.rise >= 0 && root.set > root.rise
        spacing: 6
        PixelIcon { anchors.verticalCenter: parent.verticalCenter; name: "sun"; color: Theme.inkMuted }
        Label { anchors.verticalCenter: parent.verticalCenter; text: Sun.hm(root.rise) + "–" + Sun.hm(root.set) }
        Label {
          visible: root.delta === 0      // no room beside a date
          anchors.verticalCenter: parent.verticalCenter
          text: Math.floor((root.set - root.rise) / 60) + " h " + String((root.set - root.rise) % 60).padStart(2, "0")
          tone: "muted"; size: Theme.sizeCaption; caps: false
        }
      }
    }
  }

  // ---- log ----
  // Newest first. Each entry: what happened on top, in body text; source,
  // time and log number under it. System events (power, network, profile)
  // are muted; critical ones have a red source. A click on a notification
  // shows its full text and a button to open the app.
  Column {
    y: calCol.height + 10
    width: parent.width
    spacing: 0
    Rule { width: parent.width }
    Item {
      width: parent.width; height: 32
      Label { anchors.verticalCenter: parent.verticalCenter; text: "Log" }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Button {
          anchors.verticalCenter: parent.verticalCenter
          visible: Notifs.history.length > 0
          height: 24; hitPad: 2; text: "Clear"
          onClicked: Notifs.clearHistory()
        }
        Label { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); elide: Text.ElideRight; caps: false; text: Notifs.autoReason ? "DND · " + Notifs.autoReason : "DND"; tone: "muted"; size: Theme.sizeCaption; Tip { text: parent.truncated ? parent.text : "" } }
        Toggle { checked: Notifs.dnd; onToggled: (c) => Notifs.dnd = c }
      }
    }
    Label {
      visible: Notifs.history.length === 0
      height: 22
      text: "Nothing yet"; tone: "muted"; size: Theme.sizeHint; caps: false
    }
    Repeater {
      model: root.openNo >= 0 ? Notifs.history.filter((h) => h.no === root.openNo) : Notifs.history.slice(root.page * root.perPage, (root.page + 1) * root.perPage)
      Item {
        id: entry
        required property var modelData
        required property int index
        readonly property bool open: modelData.no === root.openNo
        readonly property var app: modelData.system ? null : DesktopEntries.heuristicLookup(modelData.desktop || modelData.app)
        readonly property bool more: open || !modelData.system && (modelData.body !== "" || title.truncated || !!app)
        width: parent.width; height: Math.ceil(lines.height) + 12   // whole pixels, so the panel's bottom border shows
        Rectangle { anchors.fill: parent; visible: hit.containsMouse; color: Theme.inkFaint; opacity: 0.5 }
        MouseArea {
          id: hit
          anchors.fill: parent; enabled: entry.more
          hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onClicked: root.openNo = entry.open ? -1 : entry.modelData.no
        }
        Label {
          visible: entry.more
          anchors.right: parent.right; y: 8
          text: entry.open ? "▲" : "▼"; tone: "muted"; size: Theme.sizeCaption
        }
        Rule { visible: entry.index > 0; width: parent.width; faint: true }
        Column {
          id: lines
          y: 6; width: parent.width
          spacing: 2
          Text {
            id: title
            width: parent.width - 20
            elide: Text.ElideRight; wrapMode: entry.open ? Text.Wrap : Text.NoWrap
            text: entry.modelData.summary || entry.modelData.app
            color: entry.modelData.system ? Theme.inkMuted : Theme.ink
            font.family: Theme.sans; font.pixelSize: Theme.sizeBody
            font.weight: entry.modelData.system ? Font.Normal : Font.Medium
            textFormat: Text.PlainText; renderType: Text.NativeRendering
          }
          Row {
            spacing: 8
            Label { text: entry.modelData.app; size: Theme.sizeCaption; tone: entry.modelData.critical ? "signal" : "muted" }
            Label { text: Time.h12 ? ((entry.modelData.time.getHours() + 11) % 12 + 1) + ":" + String(entry.modelData.time.getMinutes()).padStart(2, "0") : Qt.formatTime(entry.modelData.time, "HH:mm"); size: Theme.sizeCaption; tone: "muted" }
            Label { text: String(entry.modelData.no ?? 0).padStart(3, "0"); size: Theme.sizeCaption; tone: "muted" }
          }
          Text {
            visible: entry.open && text !== ""
            width: parent.width; topPadding: 6
            text: entry.modelData.body
            wrapMode: Text.Wrap; maximumLineCount: Math.max(2, Math.min(12, Math.floor((root.room - 96) / 21))); elide: Text.ElideRight
            color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeHint; lineHeight: 1.15
            textFormat: Text.PlainText; renderType: Text.NativeRendering
          }
          Item { visible: entry.open && !!entry.app; width: 1; height: 6 }
          Button {
            visible: entry.open && !!entry.app
            height: 24; hitPad: 2; text: "OPEN APP"
            onClicked: { if (!Compositor.focusApp([entry.modelData.desktop, entry.modelData.app])) Run.app(entry.app); root.close(); }
          }
        }
      }
    }
    Item {
      visible: root.pages > 1 && root.openNo < 0
      width: parent.width; height: 32
      Label { anchors.verticalCenter: parent.verticalCenter; text: (root.page + 1) + " / " + root.pages; tone: "muted"; size: Theme.sizeCaption }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Button { visible: root.page > 0; height: 24; hitPad: 2; text: "NEWER"; onClicked: root.page -= 1 }
        Button { visible: root.page < root.pages - 1; height: 24; hitPad: 2; text: "OLDER"; onClicked: root.page += 1 }
      }
    }
  }

  MouseArea {
    parent: root.contentItem
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    // Over the log the wheel turns its pages, above it the months.
    onWheel: (w) => {
      const d = w.angleDelta.y > 0 ? -1 : 1;
      if (w.y < calCol.height + Theme.gapM) root.month(d);
      else if (root.openNo < 0) root.page = Math.max(0, Math.min(root.pages - 1, root.page + d));
    }
  }
}
