import QtQuick
import "../theme"

// Small labelled cell used by workspaces, tray, buttons and toggles.
// kind: "empty" | "occupied" | "on" (the current one: lit bar under it) |
//   "outline" (a button) | "inverse" (ink fill: the main action, today) |
//   "active" (signal fill, for attention only)
// Clickable cells show a hand cursor, get lighter on hover, and more so while
// pressed.
// interactive: false is for display only, and gives none of these.
Box {
  id: cell
  property string text: ""
  property string key: ""               // shortcut, drawn as a cap before the text
  property string kind: "occupied"
  property bool interactive: true
  property bool litSide: false          // "on": the lit bar on the left, for a stack
  property int textSize: Theme.sizeLabel
  property string tip: ""               // hover tip, see Tip.qml
  property var tipKeys: []
  property bool tipBar: false
  property int hitPad: 0                // extra clickable pixels around a small cell
  // Round with a floating pill. Box itself keeps square corners.
  property int round: 0
  default property alias content: inner.data
  signal clicked(var mouse)
  signal wheel(var wheel)

  readonly property bool hovered: mouse.containsMouse
  readonly property bool down: interactive && mouse.pressed
  readonly property bool filled: kind === "active" || kind === "inverse"
  readonly property color textColor: kind === "active" ? Theme.signalInk : kind === "inverse" ? Theme.paper
    : kind === "empty" ? Theme.inkMuted : Theme.ink
  readonly property real lineWidth: Math.ceil(line.implicitWidth)
  implicitHeight: 20
  implicitWidth: Math.max(26, Math.ceil(text !== "" ? line.implicitWidth : inner.childrenRect.width) + 12)
  readonly property color light: Qt.alpha(Theme.ink, !interactive ? 0 : down ? 0.3 : hovered ? 0.12 : 0)
  property color tint: kind === "active" ? Qt.tint(Theme.signal, light)
       : kind === "inverse" ? (down ? Qt.alpha(Theme.ink, 0.7) : hovered && interactive ? Qt.alpha(Theme.ink, 0.85) : Theme.ink)
       : kind === "on" ? Qt.tint(Theme.well, light)
       : kind === "outline" ? Qt.tint(Theme.well, light) : light
  color: round > 0 ? "transparent" : tint
  Behavior on tint { enabled: !cell.down; ColorAnimation { duration: Theme.durClose } }
  stroke: Theme.focus

  Row {
    id: line
    anchors.centerIn: parent
    visible: cell.text !== ""
    spacing: 7
    Loader {
      active: cell.key !== ""; visible: active
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: KeyCap { text: cell.key; ink: cell.textColor }
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: cell.text
      size: cell.textSize
      font.weight: cell.filled || cell.kind === "outline" ? Font.Medium : Font.Normal
      color: cell.textColor
    }
  }
  Item { id: inner; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }

  Rectangle { anchors.fill: parent; radius: cell.round; color: cell.tint; visible: cell.round > 0 }
  Lit { parent: cell; side: cell.litSide; visible: cell.kind === "on" }

  Loader { active: cell.tip !== ""; sourceComponent: Tip { target: cell; over: mouse; text: cell.tip; keys: cell.tipKeys; bar: cell.tipBar } }

  MouseArea {
    id: mouse
    anchors.fill: parent; anchors.margins: -cell.hitPad
    enabled: cell.interactive
    hoverEnabled: true
    cursorShape: cell.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onPressed: Tips.dismiss()
    onClicked: (m) => cell.clicked(m)
    onWheel: (w) => { Tips.dismiss(); w.accepted = false; cell.wheel(w); }     // a page under it still scrolls
  }
}
