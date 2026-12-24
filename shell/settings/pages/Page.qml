import QtQuick
import "../../theme"
import "../../primitives"
import ".."

// Scrolling page: header, then the page's rows (default property).
// reveal(label) scrolls to the SettingRow with that label and highlights it.
Flickable {
  id: root
  property int number: 1
  property int total: 13
  property var page: ({})
  default property alias rows: body.data
  property Item footer: null
  anchors.fill: parent
  anchors.bottomMargin: footer ? footer.height : 0
  contentHeight: col.implicitHeight + 56
  clip: true
  boundsBehavior: Flickable.StopAtBounds

  function scroll(d) { contentY = Math.max(0, Math.min(contentHeight - height, contentY + d * height * 0.8)); }
  function find(item, label) {
    for (const c of item.children) {
      if (c.highlight !== undefined && c.label === label) return c;
      const f = find(c, label); if (f) return f;
    }
    return null;
  }
  function reveal(label) {
    const r = find(body, label);
    if (!r) return;
    const y = r.mapToItem(col, 0, 0).y;
    contentY = Math.max(0, Math.min(contentHeight - height, y - height / 3));
    r.highlight = true;
    unhighlight.target = r; unhighlight.restart();
  }
  Timer { id: unhighlight; property var target; interval: 1600; onTriggered: if (target) target.highlight = false }

  Column {
    id: col
    x: 40; y: 28
    width: root.width - 80
    PageHeader {
      number: root.number; total: root.total
      title: root.page.title ?? ""; summary: root.page.summary ?? ""; writes: root.page.writes ?? ""
    }
    Column { id: body; width: parent.width }
  }
}
