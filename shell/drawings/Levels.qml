import QtQuick
import Quickshell
import "../theme"

// The last values of something as columns of blocks, newest on the right.
// values: 0..100 each. Blocks are whole device pixels, so they are even.
Canvas {
  id: root
  property var values: []
  property int columns: 20
  property int rows: 8
  property color tint: Theme.compute
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  onValuesChanged: requestPaint()
  onTintChanged: requestPaint()
  onWidthChanged: requestPaint()
  onKChanged: requestPaint()
  onPaint: {
    const c = getContext("2d"), W = width * k, H = height * k, gap = Math.max(1, Math.round(2 * k));
    c.reset();
    const at = (i, n, size) => Math.round(i * size / n);
    for (let x = 0; x < columns; x++) {
      const v = values[values.length - columns + x] ?? 0, on = v > 0 ? Math.max(1, Math.round(rows * v / 100)) : 0;
      const x0 = at(x, columns, W), w = at(x + 1, columns, W) - x0 - gap;
      for (let y = 0; y < rows; y++) {
        const y0 = at(y, rows, H), h = at(y + 1, rows, H) - y0 - gap;
        c.fillStyle = rows - y <= on ? tint : Theme.track;
        c.fillRect(x0 / k, y0 / k, w / k, h / k);
      }
    }
  }
}
