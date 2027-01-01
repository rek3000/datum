import QtQuick
import "../theme"

// A number whose changed digits move alone: 20 to 25 slides only the 5 in,
// 19 to 20 slides both. Each character is its own Text with the settle
// tick, up when the whole value rises and down when it falls. `value` sets
// the direction when the text is not a plain number (a clock: minutes since
// midnight). Text that is neither (MUTE, --) changes in place.
//   Digits { text: v; font.pixelSize: 56; color: Theme.ink }
// Characters are kept apart, so use tabular figures (tnum) for even widths.
Row {
  id: root
  property string text: ""
  property var value: undefined
  property font font
  property color color: Theme.ink
  property real distance: 4
  property bool glow: false            // dot digits in ink only (Doto)
  property int renderType: Text.NativeRendering
  property real last: NaN
  baselineOffset: rep.count ? (rep.itemAt(0)?.baselineOffset ?? 0) : 0

  // Runs once after a change, when text and value have both updated.
  function settle() {
    const v = Number(value !== undefined ? value : text);
    const dir = isNaN(v) || isNaN(last) ? 0 : v > last ? 1 : v < last ? -1 : 0;
    last = v;
    for (let i = 0; i < rep.count; i++) {
      const d = rep.itemAt(i);   // slide is gone when the item is being removed
      if (d && d.changed) { d.changed = false; if (dir !== 0 && Theme.speed > 0) d.slide?.(dir > 0 ? distance : -distance); }
    }
  }
  Component.onCompleted: last = Number(value !== undefined ? value : text)

  // A new character (9 to 10) appears without the slide; the old ones move.
  Repeater {
    id: rep
    model: root.text.length
    Text {
      required property int index
      property bool changed: false
      function slide(from) { anim.from = from; anim.restart(); }
      text: root.text.charAt(index)
      font: root.font
      color: root.color
      renderType: root.renderType
      style: Theme.textStyle; styleColor: "transparent"   // whole glyph tops, see Theme
      transform: Translate { id: tr }
      onTextChanged: { changed = true; Qt.callLater(root.settle); }
      Image {
        readonly property string mark: root.glow && Theme.lit && "0123456789:".includes(parent.text) ? parent.text : ""
        z: -1; visible: mark !== ""
        readonly property real pad: 0.3 * root.font.pixelSize
        x: -pad; y: -pad; width: parent.implicitWidth + 2 * pad; height: parent.height + 2 * pad
        source: mark ? "glow/dot" + (mark === ":" ? "colon" : mark) + ".png" : ""
      }
      NumberAnimation {
        id: anim
        target: tr; property: "y"; to: 0
        duration: Theme.durDefault
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveEmphasized
      }
    }
  }
}
