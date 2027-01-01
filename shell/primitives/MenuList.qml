import QtQuick
import "../theme"

// Menu list shared by the tour, the screenshot card and Settings search.
// model: array of { label, right } objects, or "-" for a separator.
// tip: a hover tip beside the row.
// key instead of right draws a shortcut as a key cap.
// Selection is a snap (no slide), with a lit bar on the left.
FocusScope {
  id: root
  property var model: []
  property int currentIndex: 0
  property int textSize: Theme.sizeLabel
  property int signalIndex: -1          // this row is drawn in signal red when selected (armed)
  signal activated(int index)

  implicitWidth: 260
  implicitHeight: col.implicitHeight

  function isItem(i) { return i >= 0 && i < model.length && model[i] !== "-"; }
  function step(d) {
    let i = currentIndex;
    for (let n = 0; n < model.length; n++) {
      i = (i + d + model.length) % model.length;
      if (isItem(i)) { currentIndex = i; return; }
    }
  }

  Keys.onUpPressed: step(-1)
  Keys.onDownPressed: step(1)
  Keys.onReturnPressed: if (isItem(currentIndex)) activated(currentIndex)
  Keys.onEnterPressed: if (isItem(currentIndex)) activated(currentIndex)

  Column {
    id: col
    width: parent.width
    Repeater {
      model: root.model
      Item {
        id: row
        required property var modelData
        required property int index
        readonly property bool sep: modelData === "-"
        readonly property bool on: !sep && index === root.currentIndex
        width: col.width
        height: sep ? 9 : Math.max(Theme.controlM, root.textSize + 13)

        Tip { side: true; over: rowHit; text: row.modelData.tip ?? "" }
        Rule { visible: row.sep; width: parent.width; anchors.verticalCenter: parent.verticalCenter }

        Rectangle {
          visible: !row.sep
          anchors.fill: parent
          color: row.on ? (hot ? Theme.signal : Theme.well) : "transparent"
          readonly property bool hot: row.index === root.signalIndex
          Lit { side: true; visible: row.on && !parent.hot }
          Label {
            x: 16; height: parent.height
            text: row.sep ? "" : (row.modelData.label ?? row.modelData)
            tone: row.on && parent.hot ? "signalInk" : "ink"; size: root.textSize
          }
          Label {
            anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height
            text: row.sep ? "" : (row.modelData.right ?? "")
            tone: row.on && parent.hot ? "signalInk" : "muted"; size: root.textSize
          }
          Loader {
            active: !row.sep && !!row.modelData.key
            anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
            sourceComponent: KeyCap { text: row.modelData.key; ink: row.on ? Theme.ink : Theme.inkMuted }
          }
          MouseArea {
            id: rowHit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.currentIndex = row.index
            onPressed: Tips.dismiss()
            onClicked: root.activated(row.index)
          }
        }
      }
    }
  }
}
