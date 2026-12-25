import QtQuick
import "../theme"

// Hazard stripes: bands of color and paper at 45 degrees. Only for a
// critical state (battery critical, critical notification). It counts as the
// surface's one red fill.
Canvas {
  id: root
  property color color: Theme.signal
  property int band: 6
  onColorChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onPaint: {
    const c = getContext("2d");
    c.reset();
    c.fillStyle = root.color;
    for (let x = -height; x < width + height; x += band * 2) {
      c.beginPath();
      c.moveTo(x, height);
      c.lineTo(x + band, height);
      c.lineTo(x + band + height, 0);
      c.lineTo(x + height, 0);
      c.closePath();
      c.fill();
    }
  }
}
