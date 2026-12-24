// DATUM Settings (S0 mockups). Window chrome, page list and two pages:
// Displays and Input. Data is this machine's real setup (hyprctl monitors,
// hyprctl devices, hypr/input.lua, kxkbrc).
// Rule: one red element per surface. Displays: KEEP in the revert bar.
// Input: the speed fader of the selected device.

const S_PAGES = [
  ["Appearance", "LIGHT"], ["Displays", "2"], ["Brightness and night", "100"], ["Sound", "21"],
  ["Network", "WLAN0"], ["Bluetooth", "OFF"], ["Input", "6"], ["Notifications", "ON"],
  ["Power", "BAL"], ["Shortcuts", "84"], ["Default apps", ""], ["Startup", "4"], ["About", ""],
];

const sCell = (t, on = false, cls = "b") => `<span class="cell ${on ? "i" : cls}" style="min-width:44px">${t}</span>`;
const sCells = (opts, sel) => `<span class="row" style="gap:4px">${opts.map((o) => sCell(o, o === sel)).join("")}</span>`;
const sStep = (v) => `<span class="row" style="gap:6px"><span class="cell b">◀</span><span style="min-width:190px;text-align:center;font-size:12px">${v}</span><span class="cell b">▶</span></span>`;
const sCheck = (on) => `<span class="cell ${on ? "i" : "b"}" style="min-width:52px">${on ? "ON" : "OFF"}</span>`;

// One setting row: label (+ hint), current value, control.
function sRow(label, value, control, { hint = "", dim = false } = {}) {
  return `<div class="between" style="min-height:44px;padding:8px 0;border-bottom:1px solid var(--faint);${dim ? "opacity:.45" : ""}">
    <div style="width:300px"><div style="font-size:11px">${label}</div>${hint ? `<div class="sans muted" style="font-size:12px;margin-top:3px">${hint}</div>` : ""}</div>
    <div class="muted" style="flex:1;font-size:11px">${value}</div>
    <div>${control}</div></div>`;
}
const sSection = (code, name, right = "") => `<div class="between" style="margin:26px 0 4px;padding-bottom:6px;border-bottom:1px solid var(--ink);font-size:10px">
  <span><span class="muted">${code}</span>&nbsp;&nbsp;${name}</span><span class="muted">${right}</span></div>`;

function sHeader(n, name, summary, right = "") {
  return `<div class="between" style="font-size:10px"><span class="muted">PAGE ${pad2(n)} / ${pad2(S_PAGES.length)}</span><span class="muted">${right}</span></div>
    <div class="sans" style="font-size:34px;font-weight:500;letter-spacing:-.02em;margin:10px 0 6px">${name}</div>
    <div class="sans muted" style="font-size:14px">${summary}</div>
    <div class="rule t" style="margin-top:18px"></div>`;
}

function sidebar(sel) {
  return `<div style="width:270px;border-right:1px solid var(--ink);display:flex;flex-direction:column">
    <div style="padding:16px 16px 12px">
      <div class="row" style="gap:10px">${mark}<span style="font-weight:500">SETTINGS</span></div>
      <div class="row" style="margin-top:16px;height:28px;border:1px solid var(--ink);padding:0 8px;gap:8px">
        <span class="muted">/</span><span class="sans muted" style="font-size:12px">Search all settings</span></div>
    </div>
    <div class="rule"></div>
    <div style="padding:8px 0;flex:1">${menuList(S_PAGES.map(([p, v], i) => [`<span style="width:26px;opacity:.55">${pad2(i + 1)}</span>${p}`, v]), sel, { w: 269, size: 11 })}</div>
    <div class="rule f"></div>
    <div style="padding:10px 16px;font-size:10px" class="muted">▲ ▼ PAGE &nbsp; / SEARCH &nbsp; ESC CLOSE</div>
  </div>`;
}

// Window: border-only decoration (v1), title in the bar.
function settingsWindow(sel, body, footer = "") {
  return `<div class="surface" style="position:absolute;left:240px;top:64px;width:1440px;height:984px;border:2px solid var(--ink);display:flex;background:var(--paper)">
    ${sidebar(sel)}
    <div style="flex:1;display:flex;flex-direction:column;min-width:0">
      <div style="flex:1;padding:28px 40px 0;overflow:hidden">${body}</div>
      ${footer}
    </div></div>`;
}

// ---- Displays ----
function displaysPage() {
  // Layout canvas: logical sizes at 1/8. eDP-1 1920x1080 @1.5 = 1280x720 at -1280,0.
  const k = 0.16, ox = 492, oy = 34;   // centred in the canvas
  const mon = (name, desc, x, y, w, h, sel) => `<div style="position:absolute;left:${ox + x * k}px;top:${oy + y * k}px;width:${w * k}px;height:${h * k}px;
      border:${sel ? 2 : 1}px solid var(--ink);background:${sel ? "var(--raised)" : "transparent"};padding:8px;display:flex;flex-direction:column;justify-content:space-between">
      <div class="between"><span class="none" style="font-weight:500">${name}</span>${sel ? '<span class="cell i" style="height:16px">PRIMARY</span>' : ""}</div>
      <div class="muted" style="font-size:10px">${desc}</div></div>`;
  const canvas = `<div style="position:relative;height:250px;margin-top:18px;background-image:linear-gradient(var(--ghost) 1px,transparent 1px),linear-gradient(90deg,var(--ghost) 1px,transparent 1px);background-size:20px 20px;border:1px solid var(--faint)">
      ${mon("eDP-1", "AU OPTRONICS · 1280×720 LOGICAL", -1280, 0, 1280, 720, false)}
      ${mon("HDMI-A-1", "VSP IP2407SG · 1920×1080", 0, 0, 1920, 1080, true)}
      <div class="muted" style="position:absolute;left:10px;bottom:8px;font-size:10px">DRAG TO ARRANGE · SNAPS TO EDGES</div>
      <div class="muted" style="position:absolute;right:10px;bottom:8px;font-size:10px">0,0 = HDMI-A-1 TOP LEFT</div></div>`;
  const tabs = `<div class="row" style="gap:0;margin-top:22px;border-bottom:1px solid var(--ink)">
      <span style="padding:8px 16px;border:1px solid var(--ink);border-bottom:none;background:var(--ink);color:var(--paper)">HDMI-A-1</span>
      <span style="padding:8px 16px" class="muted none">eDP-1</span></div>`;
  const rows = [
    sRow("Mode", "28 MODES", sStep("1920×1080 @ 100.00 HZ")),
    sRow("Scale", "LOGICAL 1920×1080", sCells(["1", "1.25", "1.5", "2"], "1")),
    sRow("Rotation", "", sCells(["0°", "90°", "180°", "270°"], "0°")),
    sRow("Variable refresh", "NOT SUPPORTED BY THIS SCREEN", sCheck(false), { dim: true }),
    sRow("Primary", "BAR WIDGETS AND NUMERAL", sCheck(true), { hint: "Widgets and the desktop numeral show here." }),
    sRow("Mirror", "", sCells(["OFF", '<span class="none">eDP-1</span>'], "OFF")),
    sRow("Brightness", "DDC/CI · BUS 3", `<span class="row" style="gap:10px">${ticks({ w: 220, value: 100 }).replace("var(--signal)", "var(--ink)")}<span style="width:32px;text-align:right">100</span></span>`, { hint: "Software dimming takes over if the screen ignores DDC/CI." }),
    sRow("Enabled", "", sCheck(true)),
  ].join("");
  const body = sHeader(2, "Displays", "Arrange screens, pick modes and scale. Changes apply at once and revert after 15 s unless kept.", "WRITES ~/.LOCAL/STATE/DATUM/MONITORS.LUA")
    + canvas + tabs + rows;
  const footer = `<div class="between" style="height:52px;border-top:1px solid var(--ink);padding:0 40px">
      ${legend([["▲ ▼", "ROW"], ["◀ ▶", "CHANGE"], ["TAB", "SCREEN"]])}
      <span class="row" style="gap:12px"><span>SCALE 1.25 → 1 APPLIED</span><span class="muted">REVERTS IN</span>
        <span style="font-weight:500;min-width:28px">12 S</span><span class="cell b" style="min-width:80px">REVERT</span><span class="cell a" style="min-width:80px">KEEP</span></span></div>`;
  return settingsWindow(1, body, footer);
}

// ---- Input ----
function inputPage() {
  const dev = (name, kind, speed, profile, sel = false) => {
    const v = (speed + 1) * 50;  // libinput -1..1 to 0..100
    return `<div class="between" style="min-height:44px;padding:8px 10px;margin:0 -10px;border-bottom:1px solid var(--faint);${sel ? "background:var(--raised);outline:1px solid var(--ink)" : ""}">
      <div style="width:300px"><div>${name}</div><div class="muted" style="font-size:10px;margin-top:3px">${kind}</div></div>
      <span class="row" style="gap:10px;flex:1">${ticks({ w: 260, value: v, mode: "marker" }).replace(sel ? "" : "var(--signal)", sel ? "" : "var(--ink)")}<span style="width:48px;text-align:right">${speed >= 0 ? "+" : ""}${speed.toFixed(2)}</span></span>
      ${sCells(["FLAT", "ADAPTIVE"], profile)}</div>`;
  };
  const body = sHeader(7, "Input", "Pointer speed per device, touchpad and keyboard. Mouse settings apply to this session only; Plasma keeps its own.", "WRITES ~/.LOCAL/STATE/DATUM/HYPR-INPUT.LUA")
    + sSection("A", "POINTERS", "SPEED −1 … +1 · LIBINPUT")
    + dev("Beken USB Gaming Mouse", "USB · 2 NODES", -0.2, "FLAT", true)
    + dev("Beken 2.4G Wireless Device", "2.4 GHZ RECEIVER · 2 NODES", -0.2, "FLAT")
    + dev("X6 Mouse2", "USB", 0.0, "FLAT")
    + dev("Touchpad", "PNP0C50 06CB:7E7E", 0.2, "ADAPTIVE")
    + sSection("B", "TOUCHPAD")
    + sRow("Tap to click", "", sCheck(true))
    + sRow("Natural scroll", "", sCheck(false))
    + sRow("Disable while typing", "", sCheck(false))
    + sSection("C", "KEYBOARD")
    + sRow("Repeat delay", "600 MS", sStep("600 MS"))
    + sRow("Repeat rate", "25 / S", sStep("25 / S"))
    + sRow("Layouts", "US", `<span class="row" style="gap:4px"><span class="cell i" style="min-width:44px">US</span><span class="cell b">+ ADD</span></span>`, { hint: "Also changes Plasma (kxkbrc)." })
    + sRow("Input method", "FCITX5 · RUNNING", `<span class="cell b" style="min-width:110px">CONFIGURE ↗</span>`);
  const footer = `<div class="between" style="height:52px;border-top:1px solid var(--ink);padding:0 40px">
      ${legend([["▲ ▼", "ROW"], ["◀ ▶", "SPEED"], ["SPACE", "TOGGLE"]])}
      <span class="muted">POINTER CHANGES APPLY LIVE · LAYOUT CHANGES REVERT AFTER 15 S UNLESS KEPT</span></div>`;
  return settingsWindow(6, body, footer);
}

function settingsScreen(page, mode) {
  const body = page === "displays" ? displaysPage() : inputPage();
  const title = page === "displays" ? "DATUM Settings — Displays" : "DATUM Settings — Input";
  return `<div class="${mode}"><div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    ${bar({ title })}${body}</div></div>`;
}
