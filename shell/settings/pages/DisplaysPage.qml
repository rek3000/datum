import QtQuick
import Quickshell
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Screens: a layout canvas at true logical sizes (drag to arrange, snaps to
// edges), then the selected screen's settings. Every change applies at once
// and reverts after 15 s unless kept (bar at the bottom of the window).
Page {
  id: root
  property string selected: (Displays.monitors.find((m) => Screens.isPrimary(Quickshell.screens.find((s) => s.name === m.name) ?? null)) ?? Displays.monitors[0])?.name ?? ""
  // Edits wait in `draft` until SAVE in the status bar; then they apply
  // together and the 15 s revert starts. DISCARD or leaving the page drops them.
  property var draft: []
  property var edits: []               // what changed, for the status bar
  readonly property bool dirty: edits.length > 0
  property string primary: ""          // new primary screen, saved with the rest
  function reset() { draft = Displays.monitors.map((m) => Object.assign({}, m)); edits = []; primary = ""; }
  Connections { target: Displays; function onMonitorsChanged() { if (!root.dirty) root.reset(); } }
  Component.onCompleted: reset()
  function edit(name, fields, keepPositions, what) {
    const next = draft.map((m) => m.name === name ? Object.assign({}, m, fields) : Object.assign({}, m));
    if (next.every((m) => m.disabled || m.mirror)) { Status.show("The last screen cannot be turned off"); return; }
    if (!keepPositions) Displays.arrange(next);
    draft = next;
    edits = edits.filter((e) => e.key !== name + Object.keys(fields).join()).concat([{ key: name + Object.keys(fields).join(), what }]);
  }
  function save() {
    const w = edits.filter((e) => e.key !== "primary").map((e) => e.what).join(", ");
    if (primary) Settings.set("displays.primary", primary);
    if (!w) { edits = []; primary = ""; return; }      // only the primary changed: nothing to revert
    if (Displays.apply(draft, w)) { edits = []; primary = ""; }
  }
  function setPrimary(name) {
    primary = name;
    edits = edits.filter((e) => e.key !== "primary").concat([{ key: "primary", what: name + " primary" }]);
  }
  // edits.length, not `dirty`: the binding has not updated yet in here.
  onEditsChanged: { if (edits.length) Status.draft = { text: (edits.length === 1 ? edits[0].what : edits.length + " changes: " + edits.map((e) => e.what).join(", ")) + " · not saved", save: () => root.save(), discard: () => root.reset() }; else Status.draft = null; }
  Component.onDestruction: Status.draft = null
  readonly property var mon: draft.find((m) => m.name === selected) ?? null
  readonly property var shown: draft.filter((m) => !m.disabled && !m.mirror)

  // ---- layout canvas ----
  Item {
    id: canvas
    width: parent.width; height: 270
    Item { width: 1; height: 18 }
    Rectangle {
      id: grid
      y: 18; width: parent.width; height: 250
      color: "transparent"
      border.width: Theme.hairline; border.color: Theme.inkFaint
      clip: true
      // Bounding box of all screens, fitted with a margin.
      readonly property var box: {
        const ms = root.shown; if (!ms.length) return { x: 0, y: 0, w: 1, h: 1 };
        let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
        for (const m of ms) { const l = Displays.logical(m); x0 = Math.min(x0, m.x); y0 = Math.min(y0, m.y); x1 = Math.max(x1, m.x + l.w); y1 = Math.max(y1, m.y + l.h); }
        return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
      }
      readonly property real k: Math.min((width - 160) / box.w, (height - 70) / box.h)
      readonly property real ox: (width - box.w * k) / 2 - box.x * k
      readonly property real oy: (height - box.h * k) / 2 - box.y * k + 6

      Repeater {   // faint dot grid
        model: Math.ceil(grid.width / 20) * Math.ceil(grid.height / 20)
        Rectangle { required property int index; width: 1; height: 1; color: Theme.inkFaint
          x: (index % Math.ceil(grid.width / 20)) * 20; y: Math.floor(index / Math.ceil(grid.width / 20)) * 20 }
      }
      Repeater {
        model: root.shown
        Rectangle {
          id: box
          required property var modelData
          readonly property var l: Displays.logical(modelData)
          readonly property bool sel: modelData.name === root.selected
          x: grid.ox + modelData.x * grid.k; y: grid.oy + modelData.y * grid.k
          width: l.w * grid.k; height: l.h * grid.k
          color: sel ? Theme.paperRaised : Theme.paper
          border.width: sel ? 2 : Theme.hairline; border.color: Theme.ink
          Label { x: 8; y: 6; text: box.modelData.name; caps: false; strong: true }
          Cell { visible: (root.primary || Screens.primary?.name) === box.modelData.name; anchors.right: parent.right; anchors.rightMargin: 6; y: 5; kind: "inverse"; text: "PRIMARY"; interactive: false }
          Label { x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; size: Theme.sizeCaption; tone: "muted"
            text: box.l.w + "×" + box.l.h + " · " + box.modelData.x + "," + box.modelData.y }
          MouseArea {
            anchors.fill: parent
            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: box
            drag.threshold: 4
            onPressed: root.selected = box.modelData.name
            onReleased: {
              if (Math.abs(box.x - (grid.ox + box.modelData.x * grid.k)) < 1 && Math.abs(box.y - (grid.oy + box.modelData.y * grid.k)) < 1) return;
              const want = { x: (box.x - grid.ox) / grid.k, y: (box.y - grid.oy) / grid.k };
              const p = root.snap(box.modelData, want);
              box.x = Qt.binding(() => grid.ox + box.modelData.x * grid.k);
              box.y = Qt.binding(() => grid.oy + box.modelData.y * grid.k);
              if (p.x !== box.modelData.x || p.y !== box.modelData.y)
                root.edit(box.modelData.name, { x: p.x, y: p.y }, true, box.modelData.name + " moved to " + p.x + "," + p.y);
            }
          }
        }
      }
      Label { x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; size: Theme.sizeCaption; tone: "muted"; text: "DRAG TO ARRANGE · SNAPS TO EDGES" }
      Label { anchors.right: parent.right; anchors.rightMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; size: Theme.sizeCaption; tone: "muted"; text: "LOGICAL PIXELS" }
    }
  }
  // Place `m` touching the nearest other screen: left, right, above or
  // below it, with edges aligned when close (within 1/8 of the size).
  function snap(m, want) {
    const me = Displays.logical(m);
    const others = shown.filter((o) => o.name !== m.name);
    if (!others.length) return { x: 0, y: 0 };
    let best = null;
    for (const o of others) {
      const l = Displays.logical(o);
      const alignY = (y) => { const c = [o.y, o.y + l.h - me.h]; for (const v of c) if (Math.abs(y - v) < me.h / 8) return v; return Math.max(o.y - me.h + 1, Math.min(o.y + l.h - 1, Math.round(y))); };
      const alignX = (x) => { const c = [o.x, o.x + l.w - me.w]; for (const v of c) if (Math.abs(x - v) < me.w / 8) return v; return Math.max(o.x - me.w + 1, Math.min(o.x + l.w - 1, Math.round(x))); };
      const cands = [
        { x: o.x - me.w, y: alignY(want.y) }, { x: o.x + l.w, y: alignY(want.y) },
        { x: alignX(want.x), y: o.y - me.h }, { x: alignX(want.x), y: o.y + l.h },
      ];
      for (const c of cands) {
        const d = Math.hypot(c.x - want.x, c.y - want.y);
        if (!best || d < best.d) best = { x: Math.round(c.x), y: Math.round(c.y), d };
      }
    }
    return best;
  }

  // ---- screen tabs ----
  Item { width: 1; height: 16 }
  Item {
    width: parent.width; height: 32
    Row {
      anchors.bottom: parent.bottom
      Repeater {
        model: root.draft
        Rectangle {
          required property var modelData
          readonly property bool on: modelData.name === root.selected
          width: tabLabel.implicitWidth + 32; height: 30
          color: on ? Theme.ink : "transparent"
          Label { id: tabLabel; anchors.centerIn: parent; text: parent.modelData.name; caps: false; tone: parent.on ? "paper" : "muted" }
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selected = parent.modelData.name }
        }
      }
    }
    Rule { anchors.bottom: parent.bottom; width: parent.width }
  }

  // ---- settings of the selected screen ----
  readonly property var modes: {
    if (!mon) return [];
    const seen = {}, out = [];
    for (const s of mon.modes ?? []) {
      const p = s.match(/^(\d+)x(\d+)@([\d.]+)Hz$/); if (!p) continue;
      const key = p[1] + "x" + p[2] + "@" + Math.round(+p[3] * 100) / 100;
      if (seen[key]) continue; seen[key] = true;
      out.push({ w: +p[1], h: +p[2], r: +p[3] });
    }
    // Smallest and slowest first: ◀ goes down, ▶ goes up.
    return out.sort((a, b) => (a.w * a.h - b.w * b.h) || (a.r - b.r));
  }
  readonly property int modeIndex: mon ? modes.findIndex((m) => m.w === mon.width && m.h === mon.height && Math.abs(m.r - mon.refresh) < 0.5) : -1
  function modeText(m) { return m ? m.w + "×" + m.h + " @ " + (Math.abs(m.r - Math.round(m.r)) < 0.05 ? Math.round(m.r) : m.r.toFixed(2)) + " Hz" : "—"; }

  SettingRow {
    label: "Mode"
    hint: root.modes.length + " modes."
    Stepper {
      textWidth: 240
      options: root.modes.map((m) => root.modeText(m))
      index: root.modeIndex
      onPicked: (i) => { const m = root.modes[i]; if (m && i !== root.modeIndex) root.edit(root.selected, { width: m.w, height: m.h, refresh: m.r }, false, root.selected + " mode " + m.w + "×" + m.h + "@" + Math.round(m.r)); }
      text: root.modeText(root.modes[root.modeIndex] ?? (root.mon ? { w: root.mon.width, h: root.mon.height, r: root.mon.refresh } : null))
      onStep: (d) => {
        const i = Math.max(0, Math.min(root.modes.length - 1, root.modeIndex + d)), m = root.modes[i];
        if (m && i !== root.modeIndex) root.edit(root.selected, { width: m.w, height: m.h, refresh: m.r }, false, root.selected + " mode " + m.w + "×" + m.h + "@" + Math.round(m.r));
      }
    }
  }
  SettingRow {
    label: "Scale"
    hint: root.mon ? "Logical size " + Displays.logical(root.mon).w + "×" + Displays.logical(root.mon).h + "." : ""
    Choice {
      options: [1, 1.25, 1.5, 2].map((v) => ({ label: String(v), value: v }))
      current: root.mon?.scale
      onPicked: (v) => root.edit(root.selected, { scale: v }, false, root.selected + " scale " + v)
    }
  }
  SettingRow {
    label: "Rotation"
    Choice {
      options: [{ label: "0°", value: 0 }, { label: "90°", value: 1 }, { label: "180°", value: 2 }, { label: "270°", value: 3 }]
      current: root.mon?.transform ?? 0
      onPicked: (v) => root.edit(root.selected, { transform: v }, false, root.selected + " rotation " + v * 90 + "°")
    }
  }
  SettingRow {
    label: "Variable refresh"
    dim: !(root.mon?.vrrCapable ?? false)
    hint: root.mon?.vrrCapable ? "FreeSync. Lowers the refresh rate to match games and video." : "Not supported by this screen."
    Toggle { checked: root.mon?.vrr ?? false; onToggled: (c) => { if (root.mon?.vrrCapable) root.edit(root.selected, { vrr: c }, true, root.selected + " VRR " + (c ? "on" : "off")); } }
  }
  SettingRow {
    label: "Primary"
    hint: "Desktop widgets, notifications and the tray show here."
    Toggle { checked: (root.primary || Screens.primary?.name) === root.selected; onToggled: (c) => { if (c) root.setPrimary(root.selected); } }
  }
  SettingRow {
    label: "Mirror"
    hint: "Show another screen's picture on this one."
    Choice {
      options: [{ label: "OFF", value: "" }].concat(root.draft.filter((m) => m.name !== root.selected && !m.disabled).map((m) => ({ label: m.name, value: m.name })))
      current: root.mon?.mirror ?? ""
      onPicked: (v) => root.edit(root.selected, { mirror: v }, false, v ? root.selected + " mirrors " + v : root.selected + " mirror off")
    }
  }
  SettingRow {
    label: "Enabled"
    hint: "The last screen cannot be turned off."
    Toggle { checked: !(root.mon?.disabled ?? false); onToggled: (c) => root.edit(root.selected, { disabled: !c }, false, root.selected + (c ? " on" : " off")) }
  }
}
