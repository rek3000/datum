import QtQuick
import QtQuick.Shapes
import "../theme"
import "../primitives"

// Line drawing of the real screen layout, to scale: the laptop panel (eDP)
// as a laptop, other outputs as monitors on stands, placed where Hyprland
// has them. A cable (link color) runs from the laptop to each external
// screen. Off screens are dark and parked on the right. Each screen
// carries its name and refresh rate.
Item {
  id: root
  property var monitors: []          // Displays.monitors
  property string selected: ""       // outline the screen whose settings are open
  implicitHeight: 150

  function logical(m) {
    const odd = (m.transform ?? 0) % 2 === 1;
    const s = m.scale || 1;
    return { w: (odd ? m.height : m.width) / s, h: (odd ? m.width : m.height) / s };
  }
  // Layout boxes in layout pixels; off screens go to the right of the rest.
  readonly property var boxes: {
    const on = monitors.filter((m) => !m.disabled && !m.mirror), off = monitors.filter((m) => m.disabled || m.mirror);
    let maxX = on.length ? -1e9 : 0;
    const out = on.map((m) => { const l = logical(m); maxX = Math.max(maxX, m.x + l.w); return { m, x: m.x, y: m.y, w: l.w, h: l.h }; });
    let px = maxX + 200;
    for (const m of off) { out.push({ m, x: px, y: 0, w: 1920, h: 1080 }); px += 2120; }
    return out;
  }
  readonly property real minX: boxes.length ? Math.min(...boxes.map((b) => b.x)) : 0
  readonly property real minY: boxes.length ? Math.min(...boxes.map((b) => b.y)) : 0
  readonly property real spanW: Math.max(1, (boxes.length ? Math.max(...boxes.map((b) => b.x + b.w)) : 1) - minX)
  readonly property real spanH: Math.max(1, (boxes.length ? Math.max(...boxes.map((b) => b.y + b.h)) : 1) - minY)
  // Leave room under each screen for the laptop base or the stand.
  readonly property real k: Math.min((width - 8) / spanW, (height - 34) / spanH)
  readonly property real offX: (width - spanW * k) / 2

  function rect(b) { return { x: offX + (b.x - minX) * k, y: 2 + (b.y - minY) * k, w: b.w * k, h: b.h * k }; }
  readonly property var laptop: boxes.find((b) => b.m.name.startsWith("eDP") && !b.m.disabled && !b.m.mirror)

  Repeater {
    model: root.boxes
    Item {
      id: scr
      required property var modelData
      readonly property var r: root.rect(modelData)
      readonly property bool lap: modelData.m.name.startsWith("eDP")
      readonly property bool off: modelData.m.disabled || modelData.m.mirror !== ""
      x: Math.round(r.x); y: Math.round(r.y); width: Math.round(r.w); height: Math.round(r.h)      // whole, so the corners meet

      Rectangle { anchors.fill: parent; color: scr.off ? Theme.track : Qt.tint(Theme.well, Theme.inkFaint) }
      Box { anchors.fill: parent; visible: scr.modelData.m.name === root.selected; color: "transparent"; line: Theme.focusRing; stroke: Theme.focus }
      Column {
        anchors.centerIn: parent
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: scr.modelData.m.name; strong: true; size: Theme.sizeCaption; tone: scr.off ? "muted" : "ink" }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: scr.modelData.m.disabled ? "Off" : scr.off ? "Mirror" : Math.round(scr.modelData.m.refresh) + " Hz"
      tone: "muted"; size: Theme.sizeCaption
        }
      }
      // Laptop base: a trapezoid under the panel. Monitor: neck and foot.
      Shape {
        y: parent.height; width: parent.width; height: 22
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeColor: scr.off ? Theme.inkMuted : Theme.ink; strokeWidth: 2; fillColor: "transparent"
          startX: scr.lap ? 2 : scr.width / 2; startY: 0
          PathLine { x: scr.lap ? -8 : scr.width / 2; y: scr.lap ? 10 : 14 }
          PathLine { x: scr.lap ? scr.width + 8 : scr.width / 2 - 18; y: scr.lap ? 10 : 14 }
          PathMove { x: scr.lap ? scr.width + 8 : scr.width / 2 + 18; y: scr.lap ? 10 : 14 }
          PathLine { x: scr.lap ? scr.width - 2 : scr.width / 2 - 18; y: scr.lap ? 0 : 14 }
        }
      }
    }
  }

  // Cables: laptop base right edge to the foot of each external screen.
  Repeater {
    model: root.laptop ? root.boxes.filter((b) => !b.m.disabled && !b.m.mirror && b !== root.laptop) : []
    Shape {
      id: cable
      required property var modelData
      readonly property var a: root.rect(root.laptop)
      readonly property var b: root.rect(modelData)
      readonly property real ax: b.x > a.x ? a.x + a.w + 8 : a.x - 8
      readonly property real ay: a.y + a.h + 10
      readonly property real bx: b.x + b.w / 2
      readonly property real by: b.y + b.h + 14
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: Theme.link; strokeWidth: 2; fillColor: "transparent"
        startX: cable.ax; startY: cable.ay
        PathCubic {
          x: cable.bx; y: cable.by
          control1X: cable.ax + (cable.bx - cable.ax) * 0.4; control1Y: Math.max(cable.ay, cable.by) + 16
          control2X: cable.bx - (cable.bx - cable.ax) * 0.2; control2Y: Math.max(cable.ay, cable.by) + 16
        }
      }
    }
  }
}
