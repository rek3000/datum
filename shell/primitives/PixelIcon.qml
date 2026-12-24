import QtQuick
import "../theme"
import "icons.js" as Icons

// 1-bit pixel icon from icons.js, 12 x 12 at scale 1. Each pixel is a
// filled square, so it stays sharp at whole scales.
Canvas {
  id: root
  property string name: ""
  property int px: 1
  property color color: Theme.ink
  width: 12 * px; height: 12 * px
  renderStrategy: Canvas.Cooperative
  onNameChanged: requestPaint()
  onColorChanged: requestPaint()
  onPxChanged: requestPaint()
  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const g = Icons.icons[root.name];
    if (!g) return;
    ctx.fillStyle = root.color;
    for (let y = 0; y < g.length; y++)
      for (let x = 0; x < g[y].length; x++)
        if (g[y][x] === "#") ctx.fillRect(x * root.px, y * root.px, root.px, root.px);
  }
}
