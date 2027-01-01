import QtQuick
import "../theme"

// Rectangle that can have an outline: a focus ring, or the quiet edge of a
// floating thing (line: Theme.hairline; stroke: Theme.edge). Use this and never
// Rectangle's own border: at 125 % Qt draws that border 1 pixel
// thick on one side and 2 on another, and leaves gaps at round corners.
// line: thickness, 0 for none. stroke: its color. over: draw the outline over
// the content, for content that fills the box to its edges.
Rectangle {
  id: root
  property int line: 0
  property color stroke: Theme.edge
  property bool over: false
  // The fill and the lines round alike on half a device pixel (GPU drawing).
  transform: Translate { x: 0.02; y: 0.02 }
  Rule { visible: root.line > 0; z: root.over ? 1 : 0; weight: root.line; color: root.stroke; width: root.width }
  Rule { visible: root.line > 0; z: root.over ? 1 : 0; weight: root.line; color: root.stroke; width: root.width; y: root.height - height; end: true }
  Rule { visible: root.line > 0; z: root.over ? 1 : 0; weight: root.line; color: root.stroke; height: root.height; vertical: true }
  Rule { visible: root.line > 0; z: root.over ? 1 : 0; weight: root.line; color: root.stroke; height: root.height; x: root.width - width; vertical: true; end: true }
}
