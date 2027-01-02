import QtQuick
import Quickshell
import "../theme"

// Corner-marked frame around a read-out, in dots: the hardware module look
// from the micrographics references. Draw only the corners, 3 dots each way.
Canvas {
  id: root
  property real pitch: 5
  property color color: Theme.inkMuted
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  readonly property int cell: Math.max(2, Math.round(pitch * k))
  readonly property int dot: cell < 4 ? cell : cell - Math.max(1, Math.round(cell / 7))
  readonly property int arm: 3
  smooth: false
  renderStrategy: Canvas.Cooperative
  onPaint: {
    const c = getContext("2d");
    c.reset();
    c.fillStyle = root.color;
    const cw = width * k, ch = height * k;
    for (let i = 0; i < arm; i++) {
      const d = dot / k;
      const x = i * cell / k, y = i * cell / k;
      const xr = (cw - (i + 1) * cell) / k, yb = (ch - (i + 1) * cell) / k;
      c.fillRect(x, 0, d, d); c.fillRect(0, y, d, d);
      c.fillRect(xr, 0, d, d); c.fillRect(cw / k - d, y, d, d);
      c.fillRect(x, ch / k - d, d, d); c.fillRect(0, yb, d, d);
      c.fillRect(xr, ch / k - d, d, d); c.fillRect(cw / k - d, yb, d, d);
    }
  }
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onColorChanged: requestPaint()
  onCellChanged: requestPaint()
}
