import QtQuick
import "../theme"

// Key hints, key first: [↵] Copy   [⇧ DEL] Remove   [▲][▼] Select
//   pairs: [[action, key, run], ...]
//   key    a string (one cap; a chord is one string) or an array of caps
//   run    function(i), i = the clicked cap's place. With one cap the whole
//          hint is clickable; with several, each cap is. Leave it out for
//          keys that cannot be clicked (typing a number, a drag).
// Set fill to a width to spread the hints edge to edge.
Row {
  id: root
  property var pairs: []
  property real fill: 0
  readonly property real itemsWidth: { let w = 0; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (it) w += it.width; } return w; }
  spacing: fill > 0 && pairs.length > 1 ? Math.max(8, Math.floor((fill - itemsWidth) / (pairs.length - 1))) : 18
  Repeater {
    id: rep
    model: root.pairs
    Item {
      id: hint
      required property var modelData
      readonly property var caps: typeof modelData[1] === "string" ? [modelData[1]] : Array.from(modelData[1])
      readonly property var run: modelData[2] ?? null
      readonly property bool whole: run !== null && caps.length === 1
      implicitWidth: line.implicitWidth; implicitHeight: 18
      width: implicitWidth; height: implicitHeight
      Row {
        id: line
        spacing: 6
        Row {
          spacing: 2
          Repeater {
            model: hint.caps
            KeyCap {
              id: cap
              required property string modelData
              required property int index
              text: modelData
              down: hint.whole ? all.pressed : one.pressed
              fill: (hint.whole ? all.containsMouse : one.containsMouse) ? Theme.inkFaint : "transparent"
              MouseArea {
                id: one
                enabled: hint.run !== null && !hint.whole
                anchors.fill: parent; anchors.topMargin: -5; anchors.bottomMargin: -5
                hoverEnabled: enabled
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: hint.run(cap.index)
              }
            }
          }
        }
        Label {
          height: 18
          text: hint.modelData[0]; caps: false
          tone: all.containsMouse ? "ink" : "muted"
        }
      }
      MouseArea {
        id: all
        enabled: hint.whole
        anchors.fill: parent; anchors.topMargin: -5; anchors.bottomMargin: -5
        hoverEnabled: enabled
        visible: hint.whole
        cursorShape: Qt.PointingHandCursor
        onClicked: hint.run(0)
      }
    }
  }
}
