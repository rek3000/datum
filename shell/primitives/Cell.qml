import QtQuick
import "../theme"

// Small labelled cell used by workspaces, tray, buttons and toggles.
// kind: "empty" | "occupied" | "active" (signal fill, for attention only) | "inverse" (ink fill) | "outline"
// Clickable cells show a hand cursor, a faint tint on hover, and flip while
// pressed: outline turns ink, a filled cell opens to an outline.
// interactive: false is for display only, and gives none of these.
Box {
  id: cell
  property string text: ""
  property string key: ""               // shortcut, drawn as a cap before the text
  property string kind: "occupied"
  property bool interactive: true
  property int textSize: Theme.sizeLabel
  property string tip: ""               // hover tip, see Tip.qml
  property var tipKeys: []
  property bool tipBar: false
  property int hitPad: 0                // extra clickable pixels around a small cell
  default property alias content: inner.data
  signal clicked(var mouse)
  signal wheel(var wheel)

  readonly property bool hovered: mouse.containsMouse
  readonly property bool down: interactive && mouse.pressed
  readonly property bool filled: kind === "active" || kind === "inverse"
  readonly property color textColor: down ? (filled ? Theme.ink : Theme.paper)
    : kind === "active" ? Theme.onSignal : kind === "inverse" ? Theme.paper
    : kind === "empty" ? Theme.inkMuted : Theme.ink
  readonly property real lineWidth: Math.ceil(line.implicitWidth)
  implicitHeight: 20
  implicitWidth: Math.max(26, Math.ceil(text !== "" ? line.implicitWidth : inner.childrenRect.width) + 12)
  color: down ? (filled ? Theme.paper : Theme.ink)
       : kind === "active" ? Theme.signal
       : kind === "inverse" ? (hovered && interactive ? Qt.alpha(Theme.ink, 0.85) : Theme.ink)
       : hovered && interactive ? Theme.inkFaint : "transparent"
  line: kind === "outline" || (down && filled) ? Theme.hairline : 0
  Behavior on color { enabled: !cell.down; ColorAnimation { duration: Theme.durClose } }

  Row {
    id: line
    anchors.centerIn: parent
    visible: cell.text !== ""
    spacing: 7
    Loader {
      active: cell.key !== ""; visible: active
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: KeyCap { text: cell.key; ink: cell.textColor; ground: cell.down === cell.filled ? Theme.paper : cell.kind === "active" && !cell.down ? Theme.signal : Theme.ink }
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: cell.text
      size: cell.textSize
      color: cell.textColor
    }
  }
  Item { id: inner; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }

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
