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
  property real px: 1                  // drawing pixels; 1 = 16 screen px at 100 %, 1.5 = 24
  property color color: Theme.ink
  property real level: 1                // "bat": how full, 0 to 1
  readonly property real k: QsWindow.window?.devicePixelRatio ?? 1
  readonly property int dot: Math.max(1, Math.round(px * k * 4 / 3))      // screen pixels
  readonly property real u: dot / k
  // A 12-cell drawing inside a 14-cell box: one empty cell of air on every
  // side, so small icons keep their shape next to text.
  readonly property real pad: u
  readonly property int cells: 14
  width: Math.ceil(14 * u); height: width
  smooth: false
  renderStrategy: Canvas.Cooperative
  onNameChanged: requestPaint()
  onColorChanged: requestPaint()
  onLevelChanged: requestPaint()
  onUChanged: requestPaint()
  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const g = Icons.icons[root.name];
    if (!g) return;
    ctx.fillStyle = root.color;
    const empty = root.name === "bat" ? 2 + Math.max(1, Math.round(6 * root.level)) : 12;   // first empty column
    for (let y = 0; y < g.length; y++)
      for (let x = 0; x < g[y].length; x++)
        if (g[y][x] === "#" && !(x >= empty && x < 8 && y > 3 && y < 8)) ctx.fillRect(root.pad + x * root.u, root.pad + y * root.u, root.u, root.u);
  }
}
