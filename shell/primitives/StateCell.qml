import QtQuick
import "../theme"
import "icons.js" as Icons

// One named state in one cell (docs/design-v3.md, board 12). Motion uses
// whole steps, not easing, so it ticks like a terminal.
//   idle        one square
//   busy        an arc steps around a faint ring, 12 steps a second
//   waiting     three squares light one after another
//   connecting  Wi-Fi arcs build from the dot up
//   syncing     a red marker sweeps a tick scale
//   done        a pixel check
//   error       a red cross blinks twice, then stays
//   recording   a red square blinks once a second
// framed draws the raised cell box around it.
Item {
  id: root
  property string kind: "idle"
  property bool framed: false
  property int frame: 0
  implicitWidth: 32; implicitHeight: 32

  readonly property var spec: ({
    busy: [83, 12], waiting: [400, 3], connecting: [320, 5], syncing: [70, 20],
    error: [250, 5], recording: [600, 2], idle: [0, 1], done: [0, 1],
  })[kind] ?? [0, 1]

  onKindChanged: { frame = 0; canvas.requestPaint(); }
  Timer {
    interval: Math.max(16, root.spec[0])
    running: root.visible && root.spec[0] > 0 && !(root.kind === "error" && root.frame >= 4)
    repeat: true
    onTriggered: { root.frame = (root.frame + 1) % (root.kind === "error" ? 6 : root.spec[1]); canvas.requestPaint(); }
  }

  Rectangle {
    visible: root.framed
    anchors.fill: parent
    radius: 4
    color: Theme.paperRaised
    border.width: 1; border.color: Theme.inkFaint
  }

  Canvas {
    id: canvas
    anchors.centerIn: parent
    width: 24; height: 24
    renderStrategy: Canvas.Cooperative
    Connections { target: Theme; function onInkChanged() { canvas.requestPaint(); } }
    onPaint: {
      const ctx = getContext("2d"), f = root.frame, k = root.kind;
      ctx.reset();
      const ink = Theme.ink, faint = Theme.inkFaint, red = Theme.signal;
      const pixel = (name, color, px, ox, oy, rows) => {
        const g = Icons.icons[name]; ctx.fillStyle = color;
        for (let y = 0; y < 12; y++) {
          if (rows !== undefined && y < 12 - rows) continue;
          for (let x = 0; x < 12; x++) if (g[y][x] === "#") ctx.fillRect(ox + x * px, oy + y * px, px, px);
        }
      };
      if (k === "busy") {
        ctx.lineWidth = 2.5;
        ctx.strokeStyle = faint; ctx.beginPath(); ctx.arc(12, 12, 9, 0, Math.PI * 2); ctx.stroke();
        const a = -Math.PI / 2 + f * Math.PI / 6;
        ctx.strokeStyle = ink; ctx.beginPath(); ctx.arc(12, 12, 9, a, a + Math.PI / 2); ctx.stroke();
      } else if (k === "waiting") {
        for (let i = 0; i < 3; i++) { ctx.fillStyle = i === f ? ink : faint; ctx.fillRect(3 + i * 7, 9, 5, 5); }
      } else if (k === "connecting") {
        pixel("wifi", ink, 2, 0, 0, [3, 5, 8, 10, 12][f]);
      } else if (k === "syncing") {
        ctx.fillStyle = ink;
        for (let i = 0; i <= 10; i++) ctx.fillRect(1 + i * 2.2, i % 5 === 0 ? 8 : 12, 1, i % 5 === 0 ? 8 : 4);
        ctx.fillStyle = red; ctx.fillRect(1 + f * 1.1, 6, 2, 12);
      } else if (k === "done") {
        pixel("check", ink, 2, 0, 0);
      } else if (k === "error") {
        if (f >= 4 || f % 2 === 0) pixel("cross", red, 2, 0, 0);
      } else if (k === "recording") {
        if (f === 0) { ctx.fillStyle = red; ctx.fillRect(7, 7, 10, 10); }
      } else {
        ctx.fillStyle = ink; ctx.fillRect(9, 9, 6, 6);
      }
    }
  }
}
