import QtQuick
import "../../theme"
import "../../primitives"
import ".."

// Scrolling page: header, then the page's rows (default property), in a
// 720 px column. reveal(label) scrolls to the SettingRow with that label
// and highlights it; focusRows() lists the rows Tab can reach.
Flickable {
  id: root
  property int number: 1               // unused, kept for the window
  property int total: 13
  property var page: ({})
  // Live values for the header's stub: [[key, value], ...].
  property var stub: []
  // Hero figure and drawing in the header (PageHeader.hero).
  property Component hero: null
  // A small drawing beside the title (PageHeader.aside).
  property Component aside: null
  default property alias rows: body.data
  property Item footer: null
  anchors.fill: parent
  anchors.bottomMargin: footer ? footer.height : 0
  contentHeight: col.implicitHeight + 64
  clip: true
  boundsBehavior: Flickable.StopAtBounds

  function scroll(d) { contentY = Math.max(0, Math.min(contentHeight - height, contentY + d * height * 0.8)); }
  function walk(item, out) {
    for (const c of item.children) {
      if (!c.visible) continue;
      if (c.focusable !== undefined && c.highlight !== undefined) { if (c.focusable) out.push(c); }
      else walk(c, out);
    }
    return out;
  }
  function focusRows() { return walk(body, []); }
  function find(item, label) {
    for (const c of item.children) {
      if (!c.visible) continue;
      if (c.highlight !== undefined && c.label === label) return c;
      const f = find(c, label); if (f) return f;
    }
    return null;
  }
  function show(r, where) {
    const y = r.mapToItem(col, 0, 0).y + col.y;
    if (where === "center") contentY = Math.max(0, Math.min(contentHeight - height, y - height / 3));
    else if (y < contentY + 16) contentY = Math.max(0, y - 16);
    else if (y + r.height > contentY + height - 16) contentY = Math.max(0, Math.min(contentHeight - height, y + r.height - height + 16));
  }
  function reveal(label) {
    const r = find(body, label);
    if (!r) return;
    show(r, "center");
    r.highlight = true;
    unhighlight.target = r; unhighlight.restart();
  }
  Timer { id: unhighlight; property var target; interval: 1600; onTriggered: if (target) target.highlight = false }

  // Framed groups: each visible Section heads a frame that runs to the next
  // Section or the end of the page. Rows before the first Section stay
  // outside. Recomputed when the rows change height.
  property var frames: []
  function layoutFrames() {
    const secs = [];
    for (const c of body.children) if (c.visible && c.isSection === true) secs.push(c);
    const out = [];
    secs.forEach((s, i) => {
      s.number = i + 1;
      const top = s.y + 28;
      const bottom = i + 1 < secs.length ? secs[i + 1].y : body.height;   // on the last row's rule
      out.push({ y: body.y + top, h: bottom - top });
    });
    frames = out;
  }
  Timer { id: relayout; interval: 0; onTriggered: root.layoutFrames() }
  Component.onCompleted: relayout.restart()

  // Frames sit under the rows, in the column's coordinates.
  Item {
    x: col.x; y: col.y
    Repeater {
      model: root.frames
      Rectangle {
        required property var modelData
        x: -16; y: modelData.y; width: col.width + 32; height: modelData.h
        radius: 4; color: "transparent"
        border.width: Theme.hairline; border.color: Theme.ink
      }
    }
  }
  Column {
    id: col
    x: root.width < 720 ? 32 : 64; y: 24
    width: Math.min(720, root.width - 2 * x)
    PageHeader { title: root.page.title ?? ""; summary: root.page.summary ?? ""; stub: width < 600 ? [] : root.stub; hero: root.hero; aside: root.aside }
    // Frames move when rows change height or the header grows (a hero loads).
    Column { id: body; width: parent.width; onHeightChanged: relayout.restart(); onYChanged: relayout.restart() }
  }
}
