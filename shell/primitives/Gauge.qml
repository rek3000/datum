import QtQuick
import "../theme"

// Round gauge with a numbered scale and an ink needle, after the airspeed
// dial in the v3 references. 270 degree sweep. value and max are real data.
Canvas {
  id: root
  property real value: 0
  property real max: 100
  property var labels: [0, 20, 40, 60, 80, 100]
  property string caption: ""
  width: 200; height: 200
  renderStrategy: Canvas.Cooperative
  onValueChanged: requestPaint()
  Connections { target: Theme; function onInkChanged() { root.requestPaint(); } }
  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const c = width / 2, R = c - 6, a0 = -Math.PI * 1.25, span = Math.PI * 1.5;
    const v = Math.max(0, Math.min(1, root.value / root.max));
    ctx.lineCap = "square";
    for (let i = 0; i <= 50; i++) {
      const a = a0 + span * i / 50, big = i % 10 === 0, r1 = R - (big ? 10 : 5);
      ctx.strokeStyle = i / 50 <= v ? Theme.ink : Theme.inkFaint;
      ctx.lineWidth = big ? 2 : 1.4;
      ctx.beginPath();
      ctx.moveTo(c + Math.cos(a) * r1, c + Math.sin(a) * r1);
      ctx.lineTo(c + Math.cos(a) * R, c + Math.sin(a) * R);
      ctx.stroke();
    }
    ctx.fillStyle = Theme.inkMuted;
    ctx.font = Theme.sizeCaption + "px '" + Theme.mono + "'";
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    for (let i = 0; i < root.labels.length; i++) {
      const a = a0 + span * i / (root.labels.length - 1);
      ctx.fillText(String(root.labels[i]), c + Math.cos(a) * (R - 24), c + Math.sin(a) * (R - 24));
    }
    const av = a0 + span * v;
    ctx.strokeStyle = Theme.ink;
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(c, c); ctx.lineTo(c + Math.cos(av) * (R - 14), c + Math.sin(av) * (R - 14)); ctx.stroke();
    ctx.fillStyle = Theme.ink;
    ctx.save(); ctx.translate(c, c); ctx.rotate(Math.PI / 4); ctx.fillRect(-3, -3, 6, 6); ctx.restore();
    ctx.font = Theme.sizeCaption + "px '" + Theme.mono + "'";
    ctx.fillText(root.caption.toUpperCase(), c, c + 30);
  }
}
