import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Pointer speed and profile per device, touchpad, keyboard repeat.
// State lives in settings.json (input.*); this page writes
// ~/.local/state/datum/hypr-input.lua (loaded last by hypr/init.lua) and
// applies the same Lua live with `hyprctl eval`. Mouse settings are per
// session: Plasma keeps its own (kcminputrc).
Page {
  id: root
  // Defaults match hypr/input.lua (ported from Plasma).
  function defaultsFor(group) {
    if (group.startsWith("beken")) return { speed: -0.2, profile: "flat" };
    if (group.endsWith("-touchpad")) return { speed: 0.2, profile: "adaptive" };
    if (group.startsWith("pnp0c50")) return { speed: -0.2, profile: "flat" };
    return { speed: 0, profile: "flat" };
  }
  property var hyprNames: []          // every pointer node Hyprland knows
  // One row per physical device: "beken-usb-gaming-mouse-1" joins "beken-usb-gaming-mouse".
  readonly property var groups: [...new Set(hyprNames.map((n) => n.replace(/-\d+$/, "")))].sort()
  Process {
    running: true
    command: ["hyprctl", "devices", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.hyprNames = JSON.parse(text).mice.map((m) => m.name)
            .filter((n) => !/consumer-control|system-control|ydotoold|controller|virtual/.test(n));
        } catch (e) {}
      }
    }
  }
  property string layouts: ""
  Process {
    running: true
    command: ["hyprctl", "getoption", "input:kb_layout", "-j"]
    stdout: StdioCollector { onStreamFinished: { try { root.layouts = JSON.parse(text).str.split(",").map((l) => l.trim().toUpperCase()).join(", "); } catch (e) {} } }
  }
  function dev(g) { return Object.assign(defaultsFor(g), Settings.value("input.devices")?.[g] ?? {}); }
  function setDev(g, fields) {
    const all = Object.assign({}, Settings.value("input.devices") ?? {});
    all[g] = Object.assign(dev(g), fields);
    Settings.set("input.devices", all);
  }
  readonly property var tp: Object.assign({ tap: true, natural: false, dwt: false }, Settings.value("input.touchpad") ?? {})
  readonly property int delay: Settings.value("input.repeatDelay") ?? 600
  readonly property int rate: Settings.value("input.repeatRate") ?? 25

  // Lua for Hyprland, from settings.json. Every node of a group gets the
  // group's values (receivers expose "-1", "-2" copies).
  function lua() {
    const L = ["-- Written by DATUM Settings > Input. Edit there, or delete this file."];
    const s = Settings.value("input") ?? {};
    const t = Object.assign({ tap: true, natural: false, dwt: false }, s.touchpad ?? {});
    L.push("hl.config({ input = { repeat_delay = " + (s.repeatDelay ?? 600) + ", repeat_rate = " + (s.repeatRate ?? 25)
      + ", touchpad = { tap_to_click = " + t.tap + ", natural_scroll = " + t.natural + ", disable_while_typing = " + t.dwt + " } } })");
    for (const [g, v] of Object.entries(s.devices ?? {}))
      for (const n of [g, g + "-1", g + "-2"])
        L.push('hl.device({ name = "' + n + '", sensitivity = ' + Number(v.speed).toFixed(2) + ', accel_profile = "' + v.profile + '" })');
    return L.join("\n");
  }
  Timer { id: applyLater; interval: 150; onTriggered: root.applyNow() }
  function apply() { applyLater.restart(); }
  function applyNow() {
    const code = lua();
    const path = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/hypr-input.lua";
    // hyprctl reads an argument that starts with "--" as a flag, so the
    // live copy leaves out the comment line.
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\\n" "$2" > "$1" && hyprctl eval "$3" >/dev/null', "sh", path, code,
                             code.split("\n").filter((l) => !l.startsWith("--")).join("\n")]);
  }
  function setInput(key, v) { Settings.set("input." + key, v); }
  // Every input.* write (UNDO too) rewrites the Lua and applies it.
  Connections { target: Settings; function onWritten(key) { if (key.startsWith("input.")) root.apply(); } }
  function opts(base, cur, unit) {
    const v = base.includes(cur) ? base : base.concat([cur]).sort((a, b) => a - b);
    return v.map((x, i) => ({ label: i === v.length - 1 ? x + " " + unit : String(x), value: x }));
  }

  Section { name: "POINTERS"; note: "SPEED −1 … +1" }
  Repeater {
    model: root.groups
    SettingRow {
      id: row
      required property string modelData
      readonly property var d: root.dev(modelData)
      label: modelData.endsWith("-touchpad") ? "Touchpad" : modelData.startsWith("pnp0c50") ? "Touchpad buttons" : (modelData[0].toUpperCase() + modelData.slice(1).replace(/-/g, " "))
      hint: root.hyprNames.filter((n) => n.replace(/-\d+$/, "") === modelData).length > 1 ? "Several nodes, set together." : ""
      Row {
        spacing: 12
        Fader {
          width: 200; anchors.verticalCenter: parent.verticalCenter; mode: "marker"; accent: false
          value: (row.d.speed + 1) * 50
          onMoved: (v) => root.setDev(row.modelData, { speed: Math.round((v / 50 - 1) * 20) / 20 })
          function kbStep(d) { root.setDev(row.modelData, { speed: Math.max(-1, Math.min(1, Math.round((row.d.speed + d * 0.05) * 20) / 20)) }); }
        }
        Label { width: 48; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: (row.d.speed >= 0 ? "+" : "") + row.d.speed.toFixed(2) }
        Choice { anchors.verticalCenter: parent.verticalCenter; options: ["FLAT", "ADAPTIVE"]; current: row.d.profile.toUpperCase(); onPicked: (v) => root.setDev(row.modelData, { profile: v.toLowerCase() }) }
      }
    }
  }

  Section { name: "TOUCHPAD" }
  SettingRow { label: "Tap to click"; Toggle { checked: root.tp.tap; onToggled: (c) => root.setInput("touchpad", Object.assign({}, root.tp, { tap: c })) } }
  SettingRow { label: "Natural scroll"; Toggle { checked: root.tp.natural; onToggled: (c) => root.setInput("touchpad", Object.assign({}, root.tp, { natural: c })) } }
  SettingRow { label: "Disable while typing"; Toggle { checked: root.tp.dwt; onToggled: (c) => root.setInput("touchpad", Object.assign({}, root.tp, { dwt: c })) } }

  Section { name: "KEYBOARD" }
  SettingRow {
    label: "Repeat delay"
    hint: "Wait before a held key repeats."
    Choice { options: root.opts([200, 250, 300, 400, 500, 600], root.delay, "MS"); current: root.delay; onPicked: (v) => root.setInput("repeatDelay", v) }
  }
  SettingRow {
    label: "Repeat rate"
    hint: "Repeats per second."
    Choice { options: root.opts([20, 25, 30, 40, 50], root.rate, "/ S"); current: root.rate; onPicked: (v) => root.setInput("repeatRate", v) }
  }
  SettingRow {
    label: "Layouts"
    hint: (root.layouts ? root.layouts + ". " : "") + "Shared with Plasma. Change them in Plasma's keyboard settings; both sessions follow."
    Button { text: "PLASMA KEYBOARD ↗"; onClicked: Quickshell.execDetached(["systemsettings", "kcm_keyboard"]) }
  }
  SettingRow {
    label: "Input method"
    hint: "fcitx5."
    Button { text: "CONFIGURE ↗"; onClicked: Quickshell.execDetached(["fcitx5-configtool"]) }
  }
}
