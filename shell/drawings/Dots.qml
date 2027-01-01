import QtQuick
import Quickshell
import "../theme"

// A picture from art.js. Each dot is a square of whole screen pixels with an
// even gap, so the picture is sharp at every display scale.
//   Dots { rows: Art.cairn("Zen", 13); pitch: 2.4 }
Canvas {
  id: root
  property var rows: []
  property real pitch: 6               // from one dot to the next
  property color color: Theme.ink
  property color tint: Theme.link      // "*" dots
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  readonly property int cell: Math.max(2, Math.round(pitch * k))
  readonly property int dot: cell < 4 ? cell : cell - Math.max(1, Math.round(cell / 7))   // no gap when small
  width: (rows[0]?.length ?? 0) * cell / k
  height: rows.length * cell / k
  smooth: false
  renderStrategy: Canvas.Cooperative
  onRowsChanged: requestPaint()
  onColorChanged: requestPaint()
  onTintChanged: requestPaint()
  onCellChanged: requestPaint()
  onPaint: {
    const c = getContext("2d");
    c.reset();
    const fill = { "#": root.color, "o": Qt.alpha(root.color, 0.55), "-": Qt.alpha(root.color, 0.17), "*": root.tint };
    for (const key in fill) {
      c.fillStyle = fill[key];
      for (let y = 0; y < rows.length; y++)
        for (let x = rows[y].indexOf(key); x >= 0; x = rows[y].indexOf(key, x + 1)) c.fillRect(x * cell / k, y * cell / k, dot / k, dot / k);
    }
  }
}
