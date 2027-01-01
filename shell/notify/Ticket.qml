import QtQuick
import Quickshell.Services.Notifications
import "../theme"
import "../primitives"
import "../services"
import "../drawings"
import "../drawings/art.js" as Art

// One notification: a picture or an icon, what happened, when, and the app.
// Extra actions are buttons under it. The default action has no button, because
// a click on the card runs it. A click also brings the app's window forward, so
// a chat message opens the chat instead of only marking the workspace. The line
// along the bottom is the time left. Hovering holds it. A critical one has a
// red icon and stays until it is closed.
Box {
  id: root
  over: true; line: Theme.hairline
  required property var modelData
  readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
  property string shownAt: ""         // fixed when the ticket appears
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
  Component.onCompleted: { shownAt = Time.time; inAnim.start(); }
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
    topPadding: 14; bottomPadding: 16
    spacing: 12

    Item {
      width: parent.width; height: Math.ceil(Math.max(body.implicitHeight, 36))
      // The app's picture (avatar, cover), or a sign.
      Rectangle {
        id: pic
        readonly property string src: { const i = root.modelData.image || ""; return i.startsWith("/") ? "file://" + i : i; }
        readonly property bool shown: src !== "" && img.status !== Image.Error
        x: Theme.gapM; y: 1; width: 36; height: 36
        color: root.critical ? Theme.signal : Theme.well
        PixelIcon { visible: !pic.shown && root.critical; anchors.centerIn: parent; name: "warn"; color: Theme.signalInk }
        // No picture: the cairn of the app. Each app has its own.
        Dots { visible: !pic.shown && !root.critical; anchors.centerIn: parent; pitch: 2.4; rows: Art.cairn(root.modelData.appName || "app", 12) }
        Image {
          id: img
          visible: pic.shown
          anchors.fill: parent
          source: pic.src; fillMode: Image.PreserveAspectCrop
          sourceSize: Qt.size(72, 72); asynchronous: true; smooth: true
        }
      }
      Column {
        id: body
        x: pic.x + pic.width + 12
        width: parent.width - x - Theme.gapM; spacing: 3
        Text {
          width: parent.width - 24; text: root.modelData.summary
          color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.DemiBold
          wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText
          renderType: Text.NativeRendering
        }
        Text {
          visible: text !== ""; width: parent.width; text: root.modelData.body
          color: Theme.inkMuted; font.family: Theme.sans; font.pixelSize: Theme.sizeHint
          wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText
          lineHeight: 1.1; renderType: Text.NativeRendering
        }
        Label {
          width: parent.width; elide: Text.ElideRight; topPadding: 2
          text: [root.modelData.appName, root.shownAt].filter((t) => t).join("  ·  "); tone: "muted"; size: Theme.sizeCaption
        }
      }
      Cell {
        anchors.right: parent.right; anchors.rightMargin: 8; y: -6
        width: 28; height: 28
        PixelIcon { name: "cross"; color: Theme.inkMuted }
        onClicked: root.modelData.dismiss()
      }
    }

    Flow {
      visible: root.extraActions.length > 0
      x: body.x; width: body.width; spacing: 8
      Repeater {
        model: root.extraActions
        Button {
          required property var modelData
          text: modelData.text
          width: Math.min(implicitWidth, body.width)
          onClicked: { const n = root.modelData; modelData.invoke(); if (n && !n.resident) n.dismiss(); }
        }
      }
    }
  }

  // Time left.
  Rectangle {
    visible: !root.critical
    anchors.bottom: parent.bottom
    width: parent.width * root.remain; height: 2
    color: Theme.inkMuted
  }
}
