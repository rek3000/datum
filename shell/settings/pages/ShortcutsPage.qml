import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import ".."

// Every key bind Hyprland has, with a filter and a conflict check.
// DATUM's own binds live in hypr/binds.lua; others come from hyprland.lua.
// DATUM binds can be changed: CHANGE, then press the new keys (Esc
// cancels). Changes go to ~/.local/state/datum/binds.json, which
// hypr/keys.lua applies, and Hyprland reloads. RESET goes back to the
// default. Keys Hyprland already uses never reach this window, so a taken
// combo cannot be recorded by accident.
Page {
  id: root
  property var binds: []
  property string filter: ""
  readonly property var modNames: [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]]
  function combo(b) { return modNames.filter(([m]) => b.modmask & m).map(([, n]) => n).concat([b.key.toUpperCase()]).join(" + "); }
  // ---- overrides ----
  readonly property string file: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/binds.json"
  property var overrides: ({})
  FileView {
    id: store
    path: root.file
    blockLoading: true
    printErrors: false
    atomicWrites: false
    onLoaded: { try { root.overrides = JSON.parse(text()); } catch (e) { root.overrides = {}; } }
  }
  function save(next) {
    overrides = next;
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1" && hyprctl reload >/dev/null', "sh", file, JSON.stringify(next, null, 2)]);
    reread.restart();
  }
  function setKeys(desc, combo) {
    const next = Object.assign({}, overrides);
    if (combo === null) delete next[desc]; else next[desc] = combo;
    save(next);
    Status.show(desc + " · " + (combo === null ? "default" : combo), null);
  }
  Timer { id: reread; interval: 600; onTriggered: binder.running = true }
  // The bind being recorded (its description), or "".
  property string recording: ""

  // Qt key event to Hyprland's key name, or "" for a lone modifier.
  readonly property var named: ({
    [Qt.Key_Print]: "Print", [Qt.Key_Space]: "Space", [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Return",
    [Qt.Key_Tab]: "Tab", [Qt.Key_Backspace]: "BackSpace", [Qt.Key_Delete]: "Delete", [Qt.Key_Insert]: "Insert",
    [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_PageUp]: "Page_Up", [Qt.Key_PageDown]: "Page_Down",
    [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down",
    [Qt.Key_Slash]: "slash", [Qt.Key_Comma]: "comma", [Qt.Key_Period]: "period", [Qt.Key_Semicolon]: "semicolon",
    [Qt.Key_Minus]: "minus", [Qt.Key_Equal]: "equal", [Qt.Key_Apostrophe]: "apostrophe", [Qt.Key_QuoteLeft]: "grave",
    [Qt.Key_BracketLeft]: "bracketleft", [Qt.Key_BracketRight]: "bracketright", [Qt.Key_Backslash]: "backslash",
  })
  function keyName(e) {
    if ((e.key >= Qt.Key_A && e.key <= Qt.Key_Z) || (e.key >= Qt.Key_0 && e.key <= Qt.Key_9)) return String.fromCharCode(e.key);
    if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F24) return "F" + (e.key - Qt.Key_F1 + 1);
    return named[e.key] ?? "";
  }
  function comboOf(e) {
    const k = keyName(e);
    if (!k) return "";
    const m = [];
    if (e.modifiers & Qt.MetaModifier) m.push("SUPER");
    if (e.modifiers & Qt.ControlModifier) m.push("CTRL");
    if (e.modifiers & Qt.AltModifier) m.push("ALT");
    if (e.modifiers & Qt.ShiftModifier) m.push("SHIFT");
    // A bare letter would stop that letter from typing anywhere.
    if (!m.length && !/^(Print|F\d+)$/.test(k)) return "!";
    return m.concat([k]).join(" + ");
  }

  Process {
    id: binder
    running: true
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.binds = JSON.parse(text).filter((b) => b.key || b.keycode)
            .map((b) => ({ combo: root.combo(b), mouse: !!b.mouse, datum: !!b.description, desc: b.description ?? "",
                           // Lua binds hide their arguments; DATUM's binds carry a description.
                           action: b.description || (b.dispatcher ?? "").replace(/^HL\.Dispatcher\((.*)\)$/, "$1").replace(/_/g, " ") + " · hyprland.lua" }));
        } catch (e) {}
      }
    }
  }
  readonly property var counts: { const c = {}; for (const b of binds) c[b.combo] = (c[b.combo] ?? 0) + 1; return c; }
  readonly property var conflicts: Object.keys(counts).filter((k) => counts[k] > 1)
  readonly property var shown: {
    const w = filter.toLowerCase().split(/\s+/).filter((x) => x);
    return binds.filter((b) => w.every((x) => (b.combo + " " + b.action).toLowerCase().includes(x)))
                .sort((a, b) => a.combo.localeCompare(b.combo));
  }

  Section { name: "FIND"; note: root.binds.length + " BINDS · " + (root.conflicts.length ? root.conflicts.length + " CONFLICTS" : "NO CONFLICTS") }
  SettingRow {
    label: "Filter"
    hint: "Matches keys and actions, for example: super print."
    Rectangle {
      width: 300; height: 30; color: "transparent"
      border.width: input.activeFocus ? Theme.focusRing : Theme.hairline; border.color: input.activeFocus ? Theme.signal : Theme.ink
      TextInput {
        id: input
        anchors.fill: parent; anchors.margins: 7
        font.family: Theme.mono; font.pixelSize: Theme.sizeBody; color: Theme.ink
        onTextChanged: root.filter = text
        Keys.onEscapePressed: text = ""
      }
    }
  }
  SettingRow {
    visible: root.conflicts.length > 0
    label: "Conflicts"
    hint: "Keys bound more than once."
    value: root.conflicts.join("\n")
  }

  // Takes the keys while a bind is being recorded.
  Item {
    id: catcher
    width: 1; height: 0
    focus: false
    onActiveFocusChanged: if (!activeFocus) root.recording = ""
    Keys.onPressed: (e) => {
      e.accepted = true;
      if (!root.recording) return;
      if (e.key === Qt.Key_Escape && !e.modifiers) { root.recording = ""; return; }
      const c = root.comboOf(e);
      if (c === "") return;                       // a modifier alone: wait for the key
      if (c === "!") { Status.show("Add SUPER, CTRL or ALT to the key"); return; }
      if (root.counts[c.toUpperCase()]) { Status.show(c + " is taken: " + root.binds.find((b) => b.combo === c.toUpperCase())?.action); return; }
      const d = root.recording; root.recording = "";
      root.setKeys(d, c);
    }
  }

  Section { name: "BINDS"; note: root.shown.length + " SHOWN" }
  Repeater {
    model: root.shown
    SettingRow {
      id: br
      required property var modelData
      readonly property bool rec: root.recording !== "" && root.recording === modelData.desc
      readonly property bool changed: modelData.datum && root.overrides[modelData.desc] !== undefined
      label: rec ? "Press the new keys…" : modelData.combo
      mono: true
      hint: modelData.action + (changed ? " · changed" : "")
      value: root.counts[modelData.combo] > 1 ? "Conflict" : modelData.mouse ? "Mouse" : ""
      Row {
        visible: br.modelData.datum
        spacing: 8
        Button { visible: br.changed && !br.rec; text: "RESET"; onClicked: root.setKeys(br.modelData.desc, null) }
        Button {
          text: br.rec ? "ESC CANCELS" : "CHANGE"
          onClicked: { root.recording = br.rec ? "" : br.modelData.desc; if (root.recording) catcher.forceActiveFocus(); }
        }
      }
    }
  }
}
