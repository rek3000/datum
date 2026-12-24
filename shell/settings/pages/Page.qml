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

  Column {
    id: col
    x: 64; y: 40
    width: Math.min(720, root.width - 128)
    PageHeader { title: root.page.title ?? ""; summary: root.page.summary ?? "" }
    Column { id: body; width: parent.width }
  }
}
