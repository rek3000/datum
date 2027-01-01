import QtQuick
import "../theme"

// Caption over value. Values must be real data.
Column {
  property string caption: ""
  property string value: ""
  spacing: 2
  Label { text: caption; tone: "muted" }
  Label { width: Math.min(implicitWidth, parent.width || implicitWidth); text: value; size: Theme.sizeBody; elide: Text.ElideRight }
}
