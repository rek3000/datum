import QtQuick
import "../theme"
import "../primitives"

// ◀ value ▶ for long ordered lists. With `options`, a click on the value
// opens the whole list to pick from.
Row {
  id: root
  property string text: ""
  property int textWidth: 190
  property var options: []        // strings shown in the list
  property int index: -1          // current entry in options
  signal step(int delta)
  signal picked(int index)
  readonly property string shown: text
  property bool open: false
  // Only one list open at a time; ESC closes it (window). The row is
  // raised so the list covers the rows below.
  onOpenChanged: {
    if (open) { if (Status.popup && Status.popup !== root) Status.popup.open = false; Status.popup = root; }
    else if (Status.popup === root) Status.popup = null;
    let p = parent; while (p && p.raised === undefined) p = p.parent;
    if (p) p.raised = open;
  }
  Component.onDestruction: if (Status.popup === root) Status.popup = null
  spacing: 0
  function kbStep(d) { step(d); }
  function kbActivate() { if (options.length) open = !open; }

  Cell { kind: "outline"; implicitHeight: 26; implicitWidth: 26; text: "◀"; onClicked: root.step(-1) }
  Rectangle {
    width: root.textWidth; height: 26
    color: valueMouse.containsMouse && root.options.length ? Theme.inkFaint : "transparent"
    Rectangle { width: parent.width; height: Theme.hairline; color: Theme.ink }
    Rectangle { y: parent.height - 1; width: parent.width; height: Theme.hairline; color: Theme.ink }
    Label { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.text + (root.options.length ? "  ▼" : ""); caps: false }
    MouseArea { id: valueMouse; anchors.fill: parent; hoverEnabled: true; enabled: root.options.length > 0; cursorShape: Qt.PointingHandCursor; onClicked: root.open = !root.open }

    // The list opens below the value, over the rows that follow.
    Rectangle {
      visible: root.open
      z: 100
      y: parent.height - 1; width: parent.width
      height: Math.min(list.contentHeight, 26 * 9) + 2
      color: Theme.paper
      border.width: Theme.hairline; border.color: Theme.ink
      ListView {
        id: list
        anchors.fill: parent; anchors.margins: 1
        clip: true
        model: root.options
        currentIndex: root.index
        boundsBehavior: Flickable.StopAtBounds
        Component.onCompleted: positionViewAtIndex(Math.max(0, root.index), ListView.Center)
        onVisibleChanged: if (visible) positionViewAtIndex(Math.max(0, root.index), ListView.Center)
        delegate: Rectangle {
          required property string modelData
          required property int index
          readonly property bool on: index === root.index
          width: list.width; height: 26
          color: on ? Theme.ink : itemMouse.containsMouse ? Theme.inkFaint : "transparent"
          Label { x: 10; height: parent.height; text: modelData; caps: false; tone: parent.on ? "paper" : "ink" }
          MouseArea { id: itemMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { root.open = false; root.picked(index); } }
        }
      }
    }
  }
  Cell { kind: "outline"; implicitHeight: 26; implicitWidth: 26; text: "▶"; onClicked: root.step(1) }
}
