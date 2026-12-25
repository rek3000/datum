import QtQuick
import "../theme"

// Small labelled cell used by workspaces, tray and toggles.
// kind: "empty" | "occupied" | "active" (signal fill) | "inverse" (ink fill) | "outline"
Rectangle {
  id: cell
  property string text: ""
  property string kind: "occupied"
  property bool interactive: true
  property int textSize: Theme.sizeLabel
  default property alias content: inner.data
  signal clicked(var mouse)
  signal wheel(var wheel)

  readonly property bool hovered: mouse.containsMouse
  implicitHeight: 20
  implicitWidth: Math.max(26, (label.visible ? label.implicitWidth : inner.childrenRect.width) + 12)
  radius: Theme.radiusCell
  color: kind === "active" ? Theme.signal
       : kind === "inverse" ? Theme.ink
       : hovered && interactive ? Theme.inkFaint : "transparent"
  border.width: kind === "outline" ? Theme.hairline : 0
  border.color: Theme.ink
  Behavior on color { ColorAnimation { duration: Theme.durClose } }

  Label {
    id: label
    anchors.centerIn: parent
    visible: cell.text !== ""
    text: cell.text
    size: cell.textSize
    tone: cell.kind === "active" ? "onSignal" : cell.kind === "inverse" ? "paper" : cell.kind === "empty" ? "faint" : "ink"
  }
  Item { id: inner; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: cell.interactive
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: (m) => cell.clicked(m)
    onWheel: (w) => cell.wheel(w)
  }
}
