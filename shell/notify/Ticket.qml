import QtQuick
import Quickshell.Services.Notifications
import "../theme"
import "../primitives"
import "../services"

// Notification ticket. Header: log number, app, time, close. Body: the
// app's image (avatar, cover) when it sends one, summary, body. Extra
// actions sit in a row below; the default action has no button, because
// clicking the ticket runs it. A click also brings the app's window
// forward, so a chat message opens the chat instead of only marking the
// workspace. The ink line along the bottom is the time left; hovering
// holds it. Critical tickets have a red header and stay until closed.
Box {
  id: root
  over: true
  required property var modelData
  readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
  property string shownAt: ""         // fixed when the ticket appears
  property int no: 0                  // log number, fixed when the ticket appears
  readonly property var defaultAction: modelData.actions.find((a) => a.identifier === "default") ?? null
  readonly property var extraActions: modelData.actions.filter((a) => a.identifier !== "default")
  readonly property int timeout: modelData.expireTimeout > 0 ? modelData.expireTimeout : 6000
  readonly property bool held: hover.hovered
  width: 352
  height: Math.ceil(col.implicitHeight)   // whole pixels, so the window never cuts the bottom border
  color: Theme.paperRaised

  // Rise in under the bar: the panel motion (fade plus 8 px slide down).
  opacity: 0
  transform: Translate { id: rise; y: -Theme.slideOpen }
  Component.onCompleted: { no = modelData.transient ? 0 : Notifs.seq; shownAt = Time.time; inAnim.start(); }
  ParallelAnimation {
    id: inAnim
    Ease { target: root; property: "opacity"; to: 1 }
    Ease { target: rise; property: "y"; to: 0 }
  }

  // Time left, 1 to 0. Runs only while the pointer is away.
  property real remain: 1
  NumberAnimation on remain {
    id: life
    running: !root.critical
    paused: running && root.held
    from: 1; to: 0; duration: root.timeout
    onFinished: root.modelData.expire()
  }

  // The app changed the text: the full time again.
  Connections {
    target: root.modelData
    function onSummaryChanged() { root.again(); }
    function onBodyChanged() { root.again(); }
  }
  function again() { shownAt = Time.time; if (!critical) life.restart(); }

  function open() {
    const n = modelData;
    const names = [n.desktopEntry, n.appName];
    const resident = n.resident;
    if (defaultAction) defaultAction.invoke();
    Compositor.focusApp(names);
    // invoke() may already close it (non-resident apps); dismiss only if alive.
    if (!resident && root.modelData) root.modelData.dismiss();
  }

  HoverHandler { id: hover }
  MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.PointingHandCursor; onClicked: root.open() }

  Column {
    id: col
    width: parent.width

    // Header: 014  DISCORD .............. 13:18  ×
    Rectangle {
      id: head
      width: parent.width; height: 28
      color: root.critical ? Theme.signal : "transparent"
      Label {
        x: Theme.gapM; height: parent.height; width: at.x - x - 8; elide: Text.ElideRight
        text: (root.no > 0 ? String(root.no).padStart(3, "0") + "  " : "") + (root.modelData.appName || "Notification")
        tone: root.critical ? "onSignal" : "ink"; size: Theme.sizeCaption
      }
      Label {
        id: at
        anchors.right: close.left; anchors.rightMargin: 6; height: parent.height
        text: root.shownAt; tone: root.critical ? "onSignal" : "muted"; size: Theme.sizeCaption
      }
      Rectangle {
        id: close
        anchors.right: parent.right; width: 28; height: parent.height
        color: closeHov.hovered ? (root.critical ? Theme.paper : Theme.ink) : "transparent"
        PixelIcon {
          anchors.centerIn: parent; name: "cross"
          color: closeHov.hovered ? (root.critical ? Theme.signal : Theme.paper) : (root.critical ? Theme.paper : Theme.inkMuted)
        }
        MouseArea { id: closeHov; readonly property bool hovered: containsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.modelData.dismiss() }
      }
      Rule { anchors.bottom: parent.bottom; width: parent.width }
    }

    // Body: image left when sent, text right.
    Item {
      width: parent.width
      height: Math.ceil(Math.max(body.implicitHeight, pic.visible ? pic.height : 0)) + 24
      Box {
        id: pic
        readonly property string src: { const i = root.modelData.image || ""; return i.startsWith("/") ? "file://" + i : i; }
        visible: src !== "" && img.status !== Image.Error
        x: Theme.gapM; y: 12; width: 44; height: 44
        color: "transparent"; stroke: Theme.inkFaint
        Image {
          id: img
          anchors.fill: parent; anchors.margins: Theme.hairline
          source: pic.src; fillMode: Image.PreserveAspectCrop
          sourceSize: Qt.size(88, 88); asynchronous: true; smooth: true
        }
      }
      Column {
        id: body
        x: pic.visible ? pic.x + pic.width + 12 : Theme.gapM
        y: 12; width: parent.width - x - Theme.gapM; spacing: 4
        Text {
          width: parent.width; text: root.modelData.summary
          color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Medium
          wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Text {
          visible: text !== ""; width: parent.width; text: root.modelData.body
          color: Theme.inkMuted; font.family: Theme.sans; font.pixelSize: Theme.sizeHint
          wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText
          lineHeight: 1.15
        }
      }
    }

    // Extra actions: one cell each, split by hairlines.
    Rule { visible: root.extraActions.length > 0; width: parent.width }
    Row {
      visible: root.extraActions.length > 0
      width: parent.width
      Repeater {
        model: root.extraActions
        Rectangle {
          id: act
          required property var modelData
          required property int index
          width: col.width / root.extraActions.length; height: Theme.controlM
          color: actHov.pressed ? Theme.ink : actHov.hovered ? Theme.inkFaint : "transparent"
          Rule { visible: act.index > 0; vertical: true; height: parent.height }
          Label {
            anchors.centerIn: parent; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight; text: act.modelData.text
            tone: actHov.pressed ? "paper" : "ink"; size: Theme.sizeCaption
          }
          MouseArea {
            id: actHov; readonly property bool hovered: containsMouse
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { const n = root.modelData; act.modelData.invoke(); if (n && !n.resident) n.dismiss(); }
          }
        }
      }
    }
  }

  // Time left: ink line on the bottom edge.
  Rectangle {
    visible: !root.critical
    anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.hairline; x: Theme.hairline
    width: (parent.width - 2 * Theme.hairline) * root.remain; height: 2
    color: Theme.ink; opacity: root.held ? 0.4 : 1
  }
  // Critical: hazard stripes down the left edge, under the red header.
  Stripes { visible: root.critical; x: 1; y: head.height; width: 6; height: root.height - head.height - 1; band: 3 }
}
