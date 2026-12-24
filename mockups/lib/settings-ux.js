// DATUM Settings UX proposal (v2). Same tokens and window as settings.js,
// new page anatomy. Real data from this machine.
//
// Changes shown:
//  - Content column 720 px, controls sit next to their label (not 1000 px away).
//  - Labels in sentence case sans; mono caps only for section names and keys.
//  - The control shows the state; no separate value column repeating it.
//  - Switch: a two-cell segmented control (OFF | ON), the live side filled.
//  - Choices instead of ◀ ▶ steppers when there are few common values.
//  - Section names without letter codes; one quiet rule.
//  - Status line at the bottom: what was saved, with UNDO for 6 s.
//  - Focus ring on the keyboard row; Tab moves between rows, ← → change.

const UX = {
  row(label, control, { hint = "", focus = false, dim = false, note = "" } = {}) {
    return `<div style="display:grid;grid-template-columns:1fr auto;gap:24px;align-items:center;padding:12px 12px;margin:0 -12px;
        ${focus ? "outline:2px solid var(--ink);outline-offset:-2px;" : ""}${dim ? "opacity:.45;" : ""}border-bottom:1px solid var(--ghost)">
      <div><div class="sans" style="font-size:14px;color:var(--ink)">${label}</div>
        ${hint ? `<div class="sans" style="font-size:12.5px;color:var(--muted);margin-top:3px;line-height:1.4">${hint}</div>` : ""}</div>
      <div class="row" style="gap:10px">${note ? `<span class="muted" style="font-size:10px">${note}</span>` : ""}${control}</div></div>`;
  },
  section(name, right = "") {
    return `<div class="between" style="margin:34px 0 6px;font-size:10px"><span style="font-weight:500">${name}</span><span class="muted">${right}</span></div>
      <div class="rule"></div>`;
  },
  sw(on) {
    const c = (t, a) => `<span style="display:inline-flex;align-items:center;justify-content:center;width:38px;height:22px;${a ? "background:var(--ink);color:var(--paper)" : "color:var(--muted)"}">${t}</span>`;
    return `<span style="display:inline-flex;border:1px solid var(--ink);border-radius:2px;overflow:hidden;font-size:10px">${c("OFF", !on)}${c("ON", on)}</span>`;
  },
  chips(opts, sel) {
    return `<span style="display:inline-flex;border:1px solid var(--ink);border-radius:2px;overflow:hidden;font-size:10px">${opts.map((o, i) =>
      `<span style="display:inline-flex;align-items:center;padding:0 9px;height:22px;${i ? "border-left:1px solid var(--faint);" : ""}${o === sel ? "background:var(--ink);color:var(--paper)" : ""}">${o}</span>`).join("")}</span>`;
  },
  button(t, { primary = false } = {}) {
    return `<span class="cell ${primary ? "i" : "b"}" style="height:24px;padding:0 12px">${t}</span>`;
  },
  fader(v, w = 220) { return ticks({ w, value: v }).replace("var(--signal)", "var(--ink)"); },
  header(title, summary) {
    return `<div class="sans" style="font-size:30px;font-weight:500;letter-spacing:-.02em">${title}</div>
      <div class="sans muted" style="font-size:14px;margin-top:6px;max-width:620px;line-height:1.45">${summary}</div>`;
  },
  status(text, undo = true) {
    return `<div class="between" style="height:44px;border-top:1px solid var(--ink);padding:0 40px">
      <span class="sans" style="font-size:13px">${text}</span>
      <span class="row" style="gap:14px">${undo ? UX.button("UNDO") : ""}<span class="muted" style="font-size:10px">TAB ROW · ← → CHANGE · SPACE SWITCH</span></span></div>`;
  },
  // Content column: 720 px, left-aligned with a 64 px gutter.
  page(body, status) {
    return `<div style="flex:1;display:flex;flex-direction:column;min-width:0">
      <div style="flex:1;padding:36px 64px 0;overflow:hidden"><div style="width:720px">${body}</div></div>${status}</div>`;
  },
};

function uxSidebar(sel) {
  const pages = ["Appearance", "Displays", "Brightness and night", "Sound", "Input", "Network", "Bluetooth", "Notifications", "Power", "Shortcuts", "Default apps", "Startup", "About"];
  const groups = { 0: "LOOK", 1: "DEVICES", 5: "CONNECT", 7: "SYSTEM" };
  return `<div style="width:250px;border-right:1px solid var(--ink);display:flex;flex-direction:column">
    <div style="padding:16px">
      <div class="row" style="gap:10px">${mark}<span style="font-weight:500">SETTINGS</span></div>
      <div class="row" style="margin-top:16px;height:30px;border:1px solid var(--ink);padding:0 9px;gap:8px">
        <span class="sans muted" style="font-size:13px">Search</span><span style="flex:1"></span><span class="muted" style="font-size:10px">/</span></div>
    </div>
    <div style="padding:4px 0">${pages.map((p, i) => `${groups[i] ? `<div class="muted" style="font-size:9.5px;padding:14px 16px 4px">${groups[i]}</div>` : ""}
      <div class="sans" style="height:30px;display:flex;align-items:center;padding:0 16px;font-size:13.5px;${i === sel ? "background:var(--ink);color:var(--paper)" : ""}">${p}</div>`).join("")}</div>
  </div>`;
}

function uxWindow(sel, page) {
  return `<div class="surface" style="position:absolute;left:240px;top:64px;width:1440px;height:984px;border:2px solid var(--ink);display:flex;background:var(--paper);text-transform:none">
    ${uxSidebar(sel)}${page}</div>`;
}

function uxPower() {
  const body = UX.header("Power", "When the screen dims, locks and turns off, and when the battery warns you.")
    + UX.section("WHEN IDLE", "VIDEO AND CALLS PAUSE THESE")
    + UX.row("Dim the screen", UX.chips(["NEVER", "2", "4:30", "10", "15", "30 MIN"], "4:30"))
    + UX.row("Lock", UX.chips(["NEVER", "2", "5", "10", "15", "30 MIN"], "5"), { focus: true })
    + UX.row("Turn screens off", UX.chips(["NEVER", "2", "5:30", "10", "15", "30 MIN"], "5:30"))
    + UX.row("Sleep", UX.chips(["NEVER", "15", "30", "60 MIN"], "NEVER"), { hint: "Closing the lid and the session menu still put the laptop to sleep." })
    + UX.section("BATTERY", "98 % · NOT CHARGING")
    + UX.row("Warn when low", UX.chips(["10", "15", "20", "25 %"], "15"))
    + UX.row("Warn when critical", UX.chips(["3", "5", "8 %"], "5"))
    + UX.section("SYSTEM")
    + UX.row("Power profile", UX.chips(["SAVER", "BALANCED", "PERFORMANCE"], "PERFORMANCE"), { hint: "Shared with Plasma." })
    + UX.row("When the lid closes", `<span class="sans" style="font-size:13px">Sleep</span>`, { hint: "Set by the system for both sessions. Needs an administrator." });
  return uxWindow(8, UX.page(body, UX.status("Lock after 5 min · saved")));
}

function uxNetwork() {
  const net = (name, sig, sec, state) => UX.row(
    `<span class="row" style="gap:10px">${bars(sig)}${name}</span>`,
    state === "on" ? `${UX.button("DISCONNECT")}` : UX.button("CONNECT"),
    { hint: state === "on" ? "Connected · " + sec : sec + (state === "saved" ? " · Saved" : "") });
  const body = UX.header("Network", "Wi-Fi, cable and VPN.")
    + UX.section("WI-FI", "")
    + UX.row("Wi-Fi", UX.sw(true))
    + net("Home 5G", 69, "WPA2", "on")
    + net("Home", 100, "WPA2", "saved")
    + `<div style="padding:12px;margin:0 -12px;outline:2px solid var(--ink);outline-offset:-2px">
        <div class="row" style="gap:10px"><span class="sans" style="font-size:14px">${bars(47)}&nbsp;Studio</span></div>
        <div class="row" style="gap:10px;margin-top:10px">
          <span class="row" style="width:340px;height:30px;border:2px solid var(--ink);padding:0 9px"><span style="letter-spacing:3px">••••••••</span><span style="width:1px;height:16px;background:var(--ink);margin-left:2px"></span></span>
          ${UX.button("JOIN", { primary: true })}${UX.button("CANCEL")}</div>
        <div class="sans muted" style="font-size:12.5px;margin-top:8px">The password goes to NetworkManager, as in Plasma.</div></div>`
    + net("Studio 5G", 25, "WPA2", "")
    + net("Neighbor", 22, "WPA2", "")
    + UX.section("CABLE AND TUNNELS", "10 BRIDGES HIDDEN")
    + UX.row("Ethernet", UX.sw(true), { hint: "enp4s0 · Wired connection 1 · connected" })
    + UX.row("Cloudflare WARP", `<span class="sans muted" style="font-size:13px">Connected</span>`, { hint: "Tunnel · managed by its own app" })
    + UX.row("Tailscale", `<span class="sans muted" style="font-size:13px">Connected</span>`, { hint: "Tunnel · managed by its own app" });
  return uxWindow(5, UX.page(body, UX.status("Joining Studio …", false)));
}

function bars(sig) {
  const n = sig > 75 ? 4 : sig > 50 ? 3 : sig > 25 ? 2 : 1;
  return `<span style="display:inline-flex;gap:2px;align-items:flex-end;height:12px">${[4, 7, 10, 13].map((h, i) =>
    `<i style="width:3px;height:${h}px;background:${i < n ? "var(--ink)" : "var(--faint)"}"></i>`).join("")}</span>`;
}

function uxScreen(page, mode) {
  const body = page === "power" ? uxPower() : uxNetwork();
  return `<div class="${mode}"><div class="surface" style="width:1920px;height:1080px;overflow:hidden">${bar({ title: "DATUM Settings" })}${body}</div></div>`;
}
