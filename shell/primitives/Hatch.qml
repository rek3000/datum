import QtQuick
import "../theme"

// Diagonal hatching: the texture for "empty", "off" or "not available".
// Stripes are its loud sibling for critical states (see Stripes.qml).
Canvas {
  id: root
  property color color: Theme.inkFaint
  property int gap: 6
  property real lineWidth: 1
  onColorChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  renderStrategy: Canvas.Immediate
  onPaint: {
    const c = getContext("2d");
    c.reset();
    c.strokeStyle = root.color;
    c.lineWidth = root.lineWidth;
    c.beginPath();
    for (let x = -height; x < width; x += gap) {
      c.moveTo(x, height);
      c.lineTo(x + height, 0);
    }
    c.stroke();
  }
}
