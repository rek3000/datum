import QtQuick
import "../theme"

// Caption over value. Values must be real data.
Column {
  property string caption: ""
  property string value: ""
  property real limit: 0               // the longest the value may be, 0 for any
  spacing: 2
  Label { text: caption; tone: "muted" }
  Label { width: parent.limit > 0 ? Math.min(implicitWidth, parent.limit) : implicitWidth; text: value; size: Theme.sizeBody; elide: Text.ElideRight }
}
