import QtQuick
import Quickshell
import "../theme"
import "icons.js" as Icons

// 1-bit pixel icon from icons.js, 12 x 12. Each pixel of the drawing is a
// whole number of screen pixels, so the icon is sharp at every scale. At
// 125 % a drawing pixel is 2 screen pixels, not 1.25.
Canvas {
  id: root
  property string name: ""
  property int px: 1
  property color color: Theme.ink
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  readonly property int dot: Math.max(1, Math.round(px * k * 4 / 3))      // screen pixels
  readonly property real u: dot / k
  width: Math.ceil(12 * u); height: width
  smooth: false
  renderStrategy: Canvas.Cooperative
  onNameChanged: requestPaint()
  onColorChanged: requestPaint()
  onUChanged: requestPaint()
  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const g = Icons.icons[root.name];
    if (!g) return;
    ctx.fillStyle = root.color;
    for (let y = 0; y < g.length; y++)
      for (let x = 0; x < g[y].length; x++)
        if (g[y][x] === "#") ctx.fillRect(x * root.u, y * root.u, root.u, root.u);
  }
}
