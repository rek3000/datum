import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Screens: a layout canvas at true logical sizes (drag to arrange), a shelf
// for screens that are off or mirror another one, then the settings of the
// selected screen. Edits wait in `draft` until APPLY in the status bar. Then
// they apply together, and revert after 15 s unless kept. Displays.qml has
// the geometry: an edit moves other screens only when they no longer fit.
Page {
  id: root
  property string selected: ""
  property var draft: []
  property var edits: []               // [{ key, what }], for the status bar
  readonly property bool dirty: edits.length > 0
  property string primary: ""          // new primary screen, saved with the rest
  readonly property string primaryName: primary || (Screens.primary?.name ?? "")

  readonly property var mon: draft.find((m) => m.name === selected) ?? null
  readonly property var shown: draft.filter((m) => Displays.isOn(m))
  readonly property var parked: draft.filter((m) => !Displays.isOn(m))
  readonly property bool on: Displays.isOn(mon)
  function numberOf(name) { return draft.findIndex((m) => m.name === name) + 1; }
  function find_(name) { return draft.find((m) => m.name === name) ?? null; }

  function reset() { draft = Displays.monitors.map((m) => Object.assign({}, m)); edits = []; primary = ""; pickSelected(); }
  function pickSelected() { if (!find_(selected)) selected = (find_(primaryName) ?? shown[0] ?? draft[0])?.name ?? ""; }
  // Live layout changed. Without edits, show it. With edits, keep them, but
  // follow screens that were plugged in or out.
  function sync() {
    const live = Displays.monitors;
    if (!dirty) { reset(); return; }
    const gone = draft.filter((m) => !live.some((l) => l.name === m.name)), fresh = live.filter((l) => !find_(l.name));
    if (!gone.length && !fresh.length) return;
    const next = live.map((l) => Object.assign({}, find_(l.name) ?? l));
    const left = edits.filter((e) => live.some((l) => l.name === e.name));
    if (!left.length || !next.some((m) => Displays.isOn(m))) { reset(); Status.show("The screens changed, so your edits were dropped"); return; }
    for (const m of next) if (m.mirror && !next.some((t) => t.name === m.mirror && Displays.isOn(t))) m.mirror = "";
    draft = Displays.repair(next, "", fresh[0]?.name ?? "");
    edits = left;
    if (!find_(primary)) primary = "";
    pickSelected();
  }
  Connections { target: Displays; function onMonitorsChanged() { root.sync(); } }
  Component.onCompleted: reset()

  function edit(name, fields, what, anchor) {
    if (Displays.pendingConfirm) { Status.show("Keep or revert the last change first"); return; }
    const next = Displays.edited(draft, name, fields, anchor);
    if (!next) { Status.show("One screen must stay on"); return; }
    draft = next;
    // Back at the live layout: nothing is left to apply.
    if (Displays.same(next)) { edits = edits.filter((e) => e.key === "primary"); return; }
    const key = name + Object.keys(fields).join();
    edits = edits.filter((e) => e.key !== key).concat([{ key, name, what }]);
  }
  function setPrimary(name) {
    primary = name;
    edits = edits.filter((e) => e.key !== "primary").concat(name === Screens.primary?.name ? [] : [{ key: "primary", name, what: name + " is primary" }]);
  }
  function save() {
    const w = edits.filter((e) => e.key !== "primary").map((e) => e.what).join(", ");
    if (primary) Settings.set("displays.primary", primary);
    if (w) {
      const safe = Displays.movesOnly(draft), before = Displays.monitors.map((m) => Object.assign({}, m));
      if (!Displays.apply(draft, w)) return;
      if (safe) Status.show("Layout saved", () => Displays.apply(before, "Layout"));
    }
    edits = []; primary = "";
  }
  // edits.length, not `dirty`: the binding has not updated yet in here.
  onEditsChanged: Status.draft = edits.length ? { text: edits.length === 1 ? edits[0].what : edits.length + " changes: " + edits.map((e) => e.what).join(", "), save: () => root.save(), discard: () => root.reset() } : null
  Component.onDestruction: Status.draft = null

  // ---- layout canvas ----
  Item { width: 1; height: 12 }
  Item {
    width: parent.width; height: 28
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.shown.length > 1 ? "Drag a screen to where it stands on your desk." : "One screen is on."
      font.family: Theme.sans; font.pixelSize: Theme.sizeHint; color: Theme.inkMuted; renderType: Text.NativeRendering
    }
    Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "IDENTIFY"; visible: root.shown.length > 1; onClicked: identify.restart() }
  }
  Item { width: 1; height: 12 }
  Rectangle {
    id: grid
    width: parent.width; height: 280
    color: "transparent"
    border.width: Theme.hairline; border.color: Theme.inkFaint
    clip: true
    // Bounding box of all screens, fitted with a margin.
    readonly property var box: {
      let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
      for (const m of root.shown) { const r = Displays.rect(m); x0 = Math.min(x0, r.x); y0 = Math.min(y0, r.y); x1 = Math.max(x1, r.x + r.w); y1 = Math.max(y1, r.y + r.h); }
      return x1 < x0 ? { x: 0, y: 0, w: 1920, h: 1080 } : { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
    }
    readonly property real k: Math.min((width - 140) / box.w, (height - 80) / box.h)
    readonly property real ox: (width - box.w * k) / 2 - box.x * k
    readonly property real oy: (height - box.h * k) / 2 - box.y * k
    property var target: null          // where the dragged screen will land

    Repeater {   // faint dot grid
      model: Math.ceil(grid.width / 20) * Math.ceil(grid.height / 20)
      Rectangle { required property int index; width: 1; height: 1; color: Theme.inkFaint
        x: (index % Math.ceil(grid.width / 20)) * 20; y: Math.floor(index / Math.ceil(grid.width / 20)) * 20 }
    }
    // Landing place, live during the drag.
    Rectangle {
      visible: !!grid.target
      x: grid.ox + (grid.target?.x ?? 0) * grid.k; y: grid.oy + (grid.target?.y ?? 0) * grid.k
      width: (grid.target?.w ?? 0) * grid.k; height: (grid.target?.h ?? 0) * grid.k
      color: Theme.inkFaint; border.width: 2; border.color: Theme.signal
    }
    Repeater {
      // A count, not the list: the tiles stay, so a drag is never cut off.
      model: root.draft.length
      Rectangle {
        id: tile
        required property int index
        readonly property var m: root.draft[index] ?? null
        readonly property var r: m ? Displays.rect(m) : { x: 0, y: 0, w: 0, h: 0 }
        readonly property bool sel: m?.name === root.selected
        property real dx: 0
        property real dy: 0
        visible: Displays.isOn(m)
        z: mouse.dragging ? 2 : sel ? 1 : 0
        // Whole pixels, or a hairline border can vanish.
        x: Math.round(grid.ox + r.x * grid.k + dx); y: Math.round(grid.oy + r.y * grid.k + dy)
        width: Math.round(grid.ox + (r.x + r.w) * grid.k) - Math.round(grid.ox + r.x * grid.k)
        height: Math.round(grid.oy + (r.y + r.h) * grid.k) - Math.round(grid.oy + r.y * grid.k)
        opacity: mouse.dragging ? 0.85 : 1
        clip: true
        color: sel || mouse.containsMouse ? Theme.paperRaised : Theme.paper
        border.width: sel ? 2 : Theme.hairline; border.color: Theme.ink
        Column {
          x: 10; y: 8; width: parent.width - 20; spacing: 3
          Label { width: parent.width; elide: Text.ElideRight; text: (tile.index + 1) + "  " + (tile.m?.name ?? ""); caps: false; strong: true }
          Label { width: parent.width; elide: Text.ElideRight; text: tile.m?.model ?? ""; caps: false; tone: "muted"; size: Theme.sizeCaption }
        }
        Column {
          x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; width: parent.width - 20; spacing: 3
          visible: tile.height > 84
          Label { visible: tile.m?.name === root.primaryName; text: "Primary"; size: Theme.sizeCaption; strong: true }
          Label { width: parent.width; elide: Text.ElideRight; caps: false; tone: "muted"; size: Theme.sizeCaption
            text: tile.m ? tile.m.width + "×" + tile.m.height + "  " + Math.round(tile.m.scale * 100) + "%" : "" }
        }
        MouseArea {
          id: mouse
          property bool dragging: false
          property point from
          anchors.fill: parent
          hoverEnabled: true
          preventStealing: true          // the page must not scroll during a drag
          cursorShape: root.shown.length < 2 ? Qt.PointingHandCursor : dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          function land() {
            const want = { x: tile.r.x + tile.dx / grid.k, y: tile.r.y + tile.dy / grid.k };
            const others = root.shown.filter((o) => o.name !== tile.m.name);
            return Object.assign({ w: tile.r.w, h: tile.r.h }, Displays.snap(tile.m, want, others, 10 / grid.k));
          }
          function end() { dragging = false; tile.dx = 0; tile.dy = 0; grid.target = null; }
          onPressed: (e) => { root.selected = tile.m.name; from = mapToItem(grid, e.x, e.y); }
          onPositionChanged: (e) => {
            if (!pressed || root.shown.length < 2 || Displays.pendingConfirm) return;
            const p = mapToItem(grid, e.x, e.y);
            if (!dragging && Math.hypot(p.x - from.x, p.y - from.y) < 5) return;
            dragging = true;
            tile.dx = p.x - from.x; tile.dy = p.y - from.y;
            grid.target = land();
          }
          onReleased: {
            if (!dragging) return;
            const to = land(), name = tile.m.name, moved = to.x !== tile.r.x || to.y !== tile.r.y;
            end();
            if (moved) root.edit(name, { x: to.x, y: to.y }, name + " moved");
          }
          onCanceled: end()
        }
      }
    }
  }

  // ---- shelf: screens without a place of their own ----
  Repeater {
    model: root.parked
    Item {
      id: off
      required property var modelData
      width: parent?.width ?? 0; height: 48
      Hatch { anchors.fill: parent; anchors.margins: 1; anchors.topMargin: 0 }
      Rectangle { anchors.fill: parent; anchors.topMargin: -1; color: "transparent"; border.width: Theme.hairline; border.color: off.modelData.name === root.selected ? Theme.ink : Theme.inkFaint }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selected = off.modelData.name }
      Rectangle {
        x: 10; anchors.verticalCenter: parent.verticalCenter; width: offText.implicitWidth + 12; height: 24; color: Theme.paper
        Label { id: offText; anchors.centerIn: parent; caps: false; strong: true
          text: root.numberOf(off.modelData.name) + "  " + off.modelData.name + (off.modelData.disabled ? " is off" : " mirrors " + off.modelData.mirror) }
      }
      Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
        width: back.width; height: back.height; color: Theme.paper
        Button {
          id: back
          text: off.modelData.disabled ? "TURN ON" : "STOP MIRROR"
          implicitWidth: 110
          onClicked: {
            const n = off.modelData.name;
            root.selected = n;
            if (off.modelData.disabled) root.edit(n, { disabled: false }, n + " on"); else root.edit(n, { mirror: "" }, n + " mirror off");
          }
        }
      }
    }
  }

  // ---- screen tabs ----
  Item { width: 1; height: 20 }
  Item {
    width: parent.width; height: 32
    Row {
      anchors.bottom: parent.bottom
      Repeater {
        model: root.draft
        Rectangle {
          id: tab
          required property var modelData
          required property int index
          readonly property bool cur: modelData.name === root.selected
          width: tabLabel.implicitWidth + 32; height: 32
          color: cur ? Theme.ink : tabMouse.containsMouse ? Theme.inkFaint : "transparent"
          Label { id: tabLabel; anchors.centerIn: parent; text: (tab.index + 1) + "  " + tab.modelData.name + (tab.modelData.disabled ? " (off)" : ""); caps: false; tone: tab.cur ? "paper" : "ink" }
          MouseArea { id: tabMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.selected = tab.modelData.name }
        }
      }
    }
    Rule { anchors.bottom: parent.bottom; width: parent.width }
  }

  // ---- settings of the selected screen ----
  readonly property var resolutions: mon ? Displays.resolutions(mon) : []
  readonly property var rates: mon ? Displays.rates(mon, mon.width, mon.height) : []
  readonly property var scales: mon ? Displays.scales(mon) : []
  readonly property var native_: Displays.parseMode(mon?.modes?.[0])
  readonly property var places: {
    const out = [];
    for (const o of shown) if (o.name !== selected)
      for (const s of ["left", "right", "above", "below"]) out.push({ other: o.name, side: s, text: ({ left: "Left of ", right: "Right of ", above: "Above ", below: "Below " })[s] + o.name });
    return out;
  }
  readonly property var place: Displays.sideOf(draft, selected)
  function setResolution(p) {
    if (!p) return;
    const r = Displays.nearest(Displays.rates(mon, p.w, p.h), mon.refresh);
    edit(selected, { width: p.w, height: p.h, refresh: r }, selected + " " + p.w + "×" + p.h);
  }
  function setRate(r) { if (r !== undefined) edit(selected, { refresh: r }, selected + " " + Displays.rateText(r)); }
  function setScale(s) { if (s !== undefined) edit(selected, { scale: s }, selected + " scale " + Math.round(s * 100) + "%"); }
  function setPlace(p) { if (p) edit(selected, Displays.beside(draft, selected, p.other, p.side), selected + " " + p.side + (p.side === "left" || p.side === "right" ? " of " : " ") + p.other, p.other); }

  SettingRow {
    label: "Use this screen"
    hint: [((root.mon?.make ?? "") + " " + (root.mon?.model ?? "")).trim(), root.mon?.inches ? root.mon.inches + " inch" : "", root.on && root.shown.length < 2 ? "One screen must stay on" : ""].filter((s) => s).join(" · ")
    dim: root.on && root.shown.length < 2
    Toggle { checked: !(root.mon?.disabled ?? true); onToggled: (c) => root.edit(root.selected, { disabled: !c }, root.selected + (c ? " on" : " off")) }
  }
  SettingRow {
    visible: !(root.mon?.disabled ?? true)
    label: "Resolution"
    Stepper {
      options: root.resolutions.map((p) => p.w + " × " + p.h + (root.native_ && p.w === root.native_.w && p.h === root.native_.h ? "  (recommended)" : ""))
      index: root.resolutions.findIndex((p) => p.w === root.mon?.width && p.h === root.mon?.height)
      text: options[index] ?? (root.mon ? root.mon.width + " × " + root.mon.height : "")
      textWidth: 240
      onPicked: (i) => root.setResolution(root.resolutions[i])
      onStep: (d) => { const i = Math.max(0, Math.min(options.length - 1, index + d)); if (i !== index) root.setResolution(root.resolutions[i]); }
    }
  }
  SettingRow {
    visible: !(root.mon?.disabled ?? true)
    label: "Refresh rate"
    Stepper {
      options: root.rates.map((r) => Displays.rateText(r))
      index: root.rates.indexOf(Displays.nearest(root.rates, root.mon?.refresh ?? 0))
      text: options[index] ?? (root.mon ? Displays.rateText(root.mon.refresh) : "")
      textWidth: 240
      onPicked: (i) => root.setRate(root.rates[i])
      onStep: (d) => { const i = Math.max(0, Math.min(options.length - 1, index + d)); if (i !== index) root.setRate(root.rates[i]); }
    }
  }
  SettingRow {
    visible: root.on
    label: "Scale"
    hint: "Larger makes text and windows bigger."
    Stepper {
      function name(s) { const l = Displays.logical(Object.assign({}, root.mon, { scale: s })); return Math.round(s * 100) + "%  (room for " + l.w + " × " + l.h + ")"; }
      options: root.mon ? root.scales.map((s) => name(s)) : []
      index: root.scales.findIndex((s) => Displays.sameScale(s, root.mon?.scale ?? 0))
      text: options[index] ?? (root.mon ? name(root.mon.scale) : "")
      textWidth: 240
      onPicked: (i) => root.setScale(root.scales[i])
      onStep: (d) => { const i = Math.max(0, Math.min(options.length - 1, index + d)); if (i !== index) root.setScale(root.scales[i]); }
    }
  }
  SettingRow {
    visible: root.on
    label: "Rotation"
    Choice {
      options: [{ label: "0°", value: 0 }, { label: "90°", value: 1 }, { label: "180°", value: 2 }, { label: "270°", value: 3 }]
      current: root.mon?.transform ?? 0
      onPicked: (v) => { if (v !== current) root.edit(root.selected, { transform: v }, root.selected + " rotated " + v * 90 + "°"); }
    }
  }
  SettingRow {
    visible: root.on && root.places.length > 0
    label: "Position"
    hint: "The same as dragging it."
    Stepper {
      options: root.places.map((p) => p.text)
      index: root.places.findIndex((p) => p.other === root.place?.other && p.side === root.place?.side)
      text: options[index] ?? ""
      textWidth: 240
      onPicked: (i) => root.setPlace(root.places[i])
      onStep: (d) => { const i = Math.max(0, Math.min(options.length - 1, index + d)); if (i !== index) root.setPlace(root.places[i]); }
    }
  }
  SettingRow {
    visible: root.on && root.shown.length > 1
    label: "Primary"
    hint: "Desktop widgets, notifications and the tray show here."
    value: root.primaryName === root.selected ? "This screen" : ""
    Button { visible: root.primaryName !== root.selected; text: "MAKE PRIMARY"; implicitWidth: 120; onClicked: root.setPrimary(root.selected) }
  }
  SettingRow {
    visible: !(root.mon?.disabled ?? true) && root.shown.some((m) => m.name !== root.selected)
    label: "Mirror"
    hint: "Show another screen's picture on this one."
    Choice {
      options: [{ label: "OFF", value: "" }].concat(root.shown.filter((m) => m.name !== root.selected).map((m) => ({ label: m.name, value: m.name })))
      current: root.mon?.mirror ?? ""
      onPicked: (v) => { if (v !== current) root.edit(root.selected, { mirror: v }, v ? root.selected + " mirrors " + v : root.selected + " mirror off"); }
    }
  }
  SettingRow {
    visible: root.on && (root.mon?.vrrCapable ?? false)
    label: "Variable refresh"
    hint: "FreeSync. Lowers the refresh rate to match games and video."
    Toggle { checked: root.mon?.vrrRule !== undefined ? root.mon.vrrRule > 0 : root.mon?.vrr ?? false; onToggled: (c) => root.edit(root.selected, { vrrRule: c ? 1 : 0 }, root.selected + " variable refresh " + (c ? "on" : "off")) }
  }

  // ---- identify: each real screen shows its number for 3 s ----
  Timer { id: identify; interval: 3000 }
  Variants {
    model: identify.running ? Quickshell.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "datum-identify"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      implicitWidth: 320; implicitHeight: 200
      color: Theme.paper
      Rectangle { anchors.fill: parent; color: "transparent"; border.width: 2; border.color: Theme.ink }
      Column {
        anchors.centerIn: parent; spacing: 8
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.numberOf(modelData.name); font.family: Theme.sans; font.pixelSize: Theme.sizeFigureL; font.weight: Theme.figureWeight; color: Theme.ink; renderType: Text.NativeRendering }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; caps: false; strong: true; size: Theme.sizeBody }
      }
    }
  }
}
