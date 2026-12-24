// DATUM mock component library.
// Each function returns an HTML string. Boards and full screens compose these,
// so a component looks the same everywhere it appears.
// Rule for every component: labels show real system data (sampled from this
// machine on 2026-12-24), never decorative codes or fake serial numbers.

const DATA = {
  user: "user", host: "datum", kernel: "7.3.10-xanmod",
  time: "12:52", date: "24.12.26", day: "THU", dateLong: "THU 24 DEC 2026", tz: "UTC+07",
  uptime: "4H 11M", bat: 98, batState: "NOT CHARGING", vol: 21, mem: 68, cpu: 17, temp: 54,
  net: "WLAN0", netAlt: "ETH",
  track: "Grama grass", artist: "Masahiko Satoh", pos: "02:41", len: "05:12",
  ws: [["1", "occ"], ["2", "occ"], ["3", "active"], ["5", "occ"]],
};

const pad2 = (n) => String(n).padStart(2, "0");

// seeded random so renders are stable
function rng(seed) { let s = seed; return () => (s = (s * 9301 + 49297) % 233280) / 233280; }

// ---------- glyphs (stroke icons on a 16 px grid, used only where words do not fit) ----------
const GLYPH = {
  tray_kp: '<rect x="3" y="2.5" width="10" height="11" rx="1"/><path d="M6 6h4M6 9h4"/>',
  tray_steam: '<circle cx="8" cy="8" r="5.5"/><circle cx="10" cy="6.5" r="1.6"/><path d="M3 9.5l4 1.6"/>',
  tray_vpn: '<path d="M8 2l5 2v4c0 3-2.2 5-5 6-2.8-1-5-3-5-6V4z"/>',
  tray_bt: '<path d="M5 5l6 6-3 3V2l3 3-6 6"/>',
  tray_dsp: '<path d="M2 8h2l2-5 3 10 2-5h3"/>',
  close: '<path d="M4 4l8 8M12 4l-8 8"/>',
  tri_r: '<path d="M6 4l5 4-5 4z" fill="currentColor" stroke="none"/>',
  tri_d: '<path d="M4 6l4 5 4-5z" fill="currentColor" stroke="none"/>',
  folder: '<path d="M2 4.5h4l1.2 1.5H14v6.5H2z"/>',
  app: '<rect x="2.5" y="2.5" width="11" height="11"/><path d="M2.5 5.5h11"/>',
  doc: '<path d="M4 2h5l3 3v9H4z"/><path d="M9 2v3h3"/>',
  term: '<rect x="2" y="3" width="12" height="10"/><path d="M4.5 6.5l2 1.5-2 1.5M8 10h3"/>',
};
const glyph = (k, cls = "icon") => `<svg class="${cls}" viewBox="0 0 16 16" style="color:var(--ink)">${GLYPH[k]}</svg>`;

// ---------- generative line art (used sparingly: lock screen, one widget) ----------
// Isometric wireframe terrain block, after the line-art reference.
function terrain({ w = 520, h = 420, seed = 4, rows = 34, stroke = "var(--ink)" } = {}) {
  const r = rng(seed);
  const N = 40, grid = [];
  const pts = []; for (let i = 0; i < 6; i++) pts.push([r(), r(), .4 + r() * .8]);
  for (let y = 0; y < rows; y++) {
    grid.push([]);
    for (let x = 0; x < N; x++) {
      const u = x / (N - 1), v = y / (rows - 1);
      let z = 0; for (const [px, py, a] of pts) z += a * Math.exp(-((u - px) ** 2 + (v - py) ** 2) * 9);
      z += (r() - .5) * .05;
      grid[y].push(z);
    }
  }
  const ox = w * .5, oy = h * .36, sx = w * .42, sy = h * .2, zh = h * .26;
  const P = (u, v, z) => [ox + (u - v) * sx, oy + (u + v) * sy - z * zh];
  let paths = "";
  for (let y = 0; y < rows; y += 1) {
    const d = grid[y].map((z, x) => P(x / (N - 1), y / (rows - 1), z)).map(([a, b], i) => `${i ? "L" : "M"}${a.toFixed(1)} ${b.toFixed(1)}`).join("");
    paths += `<path d="${d}" opacity="${(.35 + .65 * y / rows).toFixed(2)}"/>`;
  }
  // box edges
  const base = h * .3;
  const c = [P(0, 1, 0), P(1, 1, 0), P(1, 0, 0)];
  const e = c.map(([a, b]) => [a, b + base]);
  const edge = (p, q) => `<path d="M${p[0]} ${p[1]}L${q[0]} ${q[1]}"/>`;
  paths += edge(c[0], e[0]) + edge(c[1], e[1]) + edge(c[2], e[2]) + edge(e[0], e[1]) + edge(e[1], e[2]);
  return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" fill="none" stroke="${stroke}" stroke-width="1">${paths}</svg>`;
}

// Ring of ticks, after the "Scale" card. value 0..100 fills ticks in signal.
function dial({ size = 120, value = 50, ticks = 60, len = 9 } = {}) {
  const c = size / 2, R = c - 2; let s = "";
  for (let i = 0; i < ticks; i++) {
    const a = (i / ticks) * Math.PI * 2 - Math.PI / 2;
    const on = i / ticks < value / 100;
    const l = i % 5 === 0 ? len + 4 : len;
    s += `<line x1="${c + Math.cos(a) * (R - l)}" y1="${c + Math.sin(a) * (R - l)}" x2="${c + Math.cos(a) * R}" y2="${c + Math.sin(a) * R}" stroke="${on ? "var(--signal)" : "var(--faint)"}" stroke-width="${on ? 1.6 : 1}"/>`;
  }
  return `<svg width="${size}" height="${size}">${s}</svg>`;
}

// Horizontal ruler with fill or marker.
function ticks({ w = 240, value = 50, mode = "fill", h = 18 } = {}) {
  let s = "";
  for (let x = 0; x <= w; x += w / 40) {
    const i = Math.round(x / (w / 40)); const major = i % 10 === 0;
    s += `<line x1="${x + .5}" x2="${x + .5}" y1="${h}" y2="${h - (major ? 14 : i % 5 === 0 ? 9 : 5)}" stroke="var(--ink)" stroke-opacity="${major ? 1 : .55}"/>`;
  }
  const vx = w * value / 100;
  s += mode === "fill"
    ? `<rect x="0" y="${h - 3}" width="${vx}" height="3" fill="var(--signal)"/>`
    : `<rect x="${vx - 1}" y="0" width="2" height="${h}" fill="var(--signal)"/>`;
  return `<svg width="${w + 1}" height="${h}">${s}</svg>`;
}

// Barcode: bar heights follow audio levels when used as a visualizer.
function barcode({ n = 60, h = 40, seed = 7, levels = false } = {}) {
  const r = rng(seed); let s = "", x = 0;
  for (let i = 0; i < n; i++) {
    const w = r() < .3 ? 3 : 1, bh = levels ? h * (.25 + .75 * Math.abs(Math.sin(i * .37 + r()))) : h;
    s += `<rect x="${x}" y="${h - bh}" width="${w}" height="${bh}" fill="var(--ink)"/>`; x += w + 2;
  }
  return `<svg width="${x}" height="${h}">${s}</svg>`;
}

// ---------- bar ----------
function workspaces(style = "cells", ws = DATA.ws) {
  if (style === "cells")
    return `<span class="row" style="gap:2px">${ws.map(([n, s]) => `<span class="cell ${s === "active" ? "a" : ""}">${pad2(n)}</span>`).join("")}</span>`;
  if (style === "ruler") {
    // all 9 slots on a ruler; occupied = tall tick, active = signal block with number
    const occ = Object.fromEntries(ws.map(([n, s]) => [n, s]));
    let s = '<span class="row" style="gap:0;height:20px;align-items:flex-end">';
    for (let i = 1; i <= 9; i++) {
      const st = occ[i];
      s += st === "active"
        ? `<span class="cell a" style="height:18px;min-width:22px;padding:0 4px">${pad2(i)}</span>`
        : `<span style="width:14px;display:flex;justify-content:center"><span style="width:1px;height:${st ? 14 : 6}px;background:var(--ink);opacity:${st ? 1 : .4}"></span></span>`;
    }
    return s + "</span>";
  }
  if (style === "matrix") {
    // each workspace a 2x2 dot block; filled dots = window count (real data, max 4)
    const counts = { 1: 2, 2: 1, 3: 3, 5: 1 };
    let s = '<span class="row" style="gap:8px">';
    for (const [n, st] of ws) {
      let dots = "";
      for (let k = 0; k < 4; k++) dots += `<i style="width:5px;height:5px;background:${k < counts[n] ? (st === "active" ? "var(--signal)" : "var(--ink)") : "var(--faint)"}"></i>`;
      s += `<span class="row" style="gap:5px"><span class="${st === "active" ? "" : "muted"}">${n}</span><span style="display:grid;grid-template-columns:5px 5px;gap:2px">${dots}</span></span>`;
    }
    return s + "</span>";
  }
}

function tray(items = ["tray_kp", "tray_steam", "tray_vpn", "tray_dsp"], attention = 1) {
  return `<span class="row" style="gap:2px">${items.map((k, i) => `<span class="cell" style="min-width:22px;padding:0;position:relative">${glyph(k)}${i === attention ? '<i style="position:absolute;top:2px;right:3px;width:4px;height:4px;background:var(--signal)"></i>' : ""}</span>`).join("")}</span>`;
}

const sep = '<span style="width:1px;height:14px;background:var(--faint)"></span>';
const mark = '<span style="display:inline-grid;grid-template-columns:7px 7px;gap:2px"><i style="height:7px;background:var(--ink)"></i><i style="height:7px;border:1px solid var(--ink)"></i><i style="height:7px;border:1px solid var(--ink)"></i><i style="height:7px;background:var(--ink)"></i></span>';

function status({ compact = false } = {}) {
  return compact
    ? `<span class="kv"><span>BAT</span><span>${DATA.bat}</span></span>`
    : `<span class="kv"><span>NET</span><span>${DATA.net}</span></span><span class="kv"><span>VOL</span><span>${DATA.vol}</span></span><span class="kv"><span>BAT</span><span>${DATA.bat}</span></span>`;
}

function bar({ variant = "ruled", ws = "cells", title = "ghostty — ~/Projects/personal/desktop/datum", width = 1920 } = {}) {
  const clock = `<span class="kv"><span>${DATA.day}</span><span>${DATA.date}</span></span><span style="font-weight:500">${DATA.time}</span>`;
  if (variant === "ruled")
    return `<div class="surface" style="width:${width}px;height:32px;border-bottom:1px solid var(--ink);display:grid;grid-template-columns:1fr auto 1fr;align-items:center;padding:0 16px">
      <div class="row" style="gap:14px">${mark}<span style="font-weight:500">DATUM</span>${sep}${workspaces(ws)}</div>
      <div class="row" style="gap:10px;align-items:baseline"><span class="muted">WIN</span><span class="sans" style="font-size:12px">${title}</span></div>
      <div class="row" style="gap:14px;justify-content:flex-end">${tray()}${sep}${status()}${sep}${clock}</div></div>`;
  if (variant === "islands") {
    const isl = (c) => `<div class="row" style="gap:12px;height:28px;padding:0 12px;background:var(--raised);border:1px solid var(--ink);border-radius:2px">${c}</div>`;
    return `<div class="surface" style="width:${width}px;height:44px;background:transparent;display:flex;justify-content:space-between;align-items:center;padding:0 12px">
      ${isl(`${mark}${workspaces(ws)}`)}${isl(`<span class="sans" style="font-size:12px">${title}</span>`)}${isl(`${tray()}${sep}${status()}${sep}${clock}`)}</div>`;
  }
  if (variant === "quiet")
    return `<div class="surface" style="width:${width}px;height:28px;display:grid;grid-template-columns:1fr auto 1fr;align-items:center;padding:0 16px;background:transparent">
      <div class="row" style="gap:14px">${workspaces(ws)}</div>
      <div></div>
      <div class="row" style="gap:14px;justify-content:flex-end">${status({ compact: true })}${sep}<span style="font-weight:500">${DATA.time}</span></div></div>`;
}

function rail({ h = 1080 } = {}) {
  // vertical side rail, Pond-like; tested and compared against the top bar
  return `<div class="surface" style="width:56px;height:${h}px;border-right:1px solid var(--ink);display:flex;flex-direction:column;align-items:center;padding:14px 0;gap:14px">
    ${mark}<div class="rule" style="width:24px"></div>
    ${DATA.ws.map(([n, s]) => `<span class="cell ${s === "active" ? "a" : ""}">${pad2(n)}</span>`).join("")}
    <div style="flex:1"></div>
    <div style="display:flex;flex-direction:column;gap:4px">${["tray_kp", "tray_steam", "tray_vpn"].map((k) => `<span class="cell" style="padding:0">${glyph(k)}</span>`).join("")}</div>
    <div class="rule" style="width:24px"></div>
    <span class="muted">${DATA.bat}</span><span style="font-weight:500;writing-mode:vertical-rl;transform:rotate(180deg);letter-spacing:.12em">${DATA.time}</span></div>`;
}

// ---------- menus (tray menus, power menu, launcher list share this) ----------
function menuList(items, sel = 0, { w = 260, size = 11, cursor = true } = {}) {
  return `<div style="width:${w}px">${items.map((it, i) => {
    if (it === "-") return '<div class="rule f" style="margin:4px 0"></div>';
    const [label, right = ""] = Array.isArray(it) ? it : [it];
    const on = i === sel;
    return `<div class="between" style="height:${size + 13}px;padding:0 8px 0 0;font-size:${size}px;${on ? "background:var(--ink);color:var(--paper)" : ""}">
      <span class="row"><span style="width:20px;text-align:center">${on && cursor ? "▶" : ""}</span>${label}</span><span style="${on ? "opacity:.7" : "color:var(--muted)"}">${right}</span></div>`;
  }).join("")}</div>`;
}

function card(head, body, { w = 320, right = "" } = {}) {
  return `<div style="width:${w}px;background:var(--raised);border:1px solid var(--ink)">
    <div class="between" style="padding:7px 10px;border-bottom:1px solid var(--ink);font-size:10px"><span>${head}</span><span class="muted">${right}</span></div>
    <div style="padding:10px">${body}</div></div>`;
}

const legend = (pairs) => `<div class="legend" style="font-size:10px">${pairs.map(([a, k]) => `<span>${a} : <b>${k}</b></span>`).join("")}</div>`;

// ---------- launcher ----------
function launcher(variant = "menu", { w = 560 } = {}) {
  const results = [["FIREFOX", "APP"], ["FIREFOX DEVELOPER EDITION", "APP"], ["FIRECRAWL", "DIR"], ["FIREWALL", "SETTINGS"]];
  if (variant === "menu")
    return `<div class="surface" style="width:${w}px;padding:20px 22px;background:var(--raised);border:1px solid var(--ink)">
      <div class="row" style="gap:14px;margin-bottom:16px"><span style="flex:1;border-top:2px dashed var(--ink)"></span><span style="font-size:14px">RUN</span><span style="flex:1;border-top:2px dashed var(--ink)"></span></div>
      <div class="row" style="gap:10px;font-size:18px;padding-bottom:10px;border-bottom:2px solid var(--ink)"><span>▶</span><span class="none">fire</span><span style="width:9px;height:20px;background:var(--ink)"></span><span class="muted" style="margin-left:auto;font-size:10px">4 MATCHES</span></div>
      <div style="margin:12px 0">${menuList(results, 0, { w: w - 44, size: 13 })}</div>
      <div class="rule" style="margin-bottom:10px"></div>${legend([["SELECT", "▲ ▼"], ["OPEN", "↵"], ["MODE", "> = : @"], ["END", "ESC"]])}</div>`;
  if (variant === "spotlight")
    return `<div class="surface" style="width:${w}px;background:var(--raised);border:1px solid var(--ink)">
      <div class="row" style="gap:12px;height:52px;padding:0 18px;font-size:20px"><span class="sans" style="font-size:22px">fire</span><span style="width:2px;height:24px;background:var(--signal)"></span><span class="muted" style="margin-left:auto;font-size:10px">APPS · FILES · CMD</span></div>
      <div class="rule"></div>
      <div style="padding:6px 0">${results.map(([n, t], i) => `<div class="between" style="height:34px;padding:0 18px;${i === 0 ? "background:var(--ink);color:var(--paper)" : ""}"><span class="sans" style="font-size:14px">${n.charAt(0) + n.slice(1).toLowerCase()}</span><span style="font-size:10px;${i === 0 ? "opacity:.7" : "color:var(--muted)"}">${t}</span></div>`).join("")}</div></div>`;
  if (variant === "finder") {
    // grouped list with disclosure triangles, after the System 7 Finder list view
    const row = (open, icon, name, meta, depth = 0, sel = false) => `<div class="between" style="height:24px;padding-right:12px;${sel ? "background:var(--ink);color:var(--paper)" : ""}">
      <span class="row" style="gap:6px;padding-left:${8 + depth * 22}px">${open === null ? '<span style="width:13px"></span>' : `<svg class="icon" viewBox="0 0 16 16" style="color:${sel ? "var(--paper)" : "var(--ink)"};stroke:none">${GLYPH[open ? "tri_d" : "tri_r"]}</svg>`}<svg class="icon" viewBox="0 0 16 16" style="stroke:${sel ? "var(--paper)" : "var(--ink)"}">${GLYPH[icon]}</svg><span class="sans" style="font-size:13px">${name}</span></span>
      <span style="font-size:10px;${sel ? "opacity:.7" : "color:var(--muted)"}">${meta}</span></div>`;
    return `<div class="surface" style="width:${w}px;background:var(--raised);border:1px solid var(--ink)">
      <div class="between" style="height:24px;padding:0 10px;border-bottom:1px solid var(--ink);font-size:10px"><span>7 ITEMS</span><span class="none sans" style="font-size:13px">fire</span><span class="muted">↵ OPEN</span></div>
      <div class="between" style="height:20px;padding:0 12px 0 30px;border-bottom:1px solid var(--faint);font-size:10px" class="muted"><span class="muted">NAME</span><span class="muted">KIND</span></div>
      ${row(true, "folder", "Applications", "3")}${row(null, "app", "Firefox", "APP", 1, true)}${row(null, "app", "Firefox Developer Edition", "APP", 1)}${row(null, "app", "Firewall", "SETTINGS", 1)}
      ${row(true, "folder", "Files", "2")}${row(null, "folder", "firecrawl", "~/Projects/personal/third-party", 1)}${row(null, "doc", "firefox-profile.md", "~/Notes", 1)}
      ${row(false, "folder", "Commands", "2")}</div>`;
  }
}

// ---------- notifications ----------
function notification(variant = "ticket", { w = 340 } = {}) {
  const app = "SURFSHARK", sum = "Connected to Singapore", body = "Session restored from KWallet.";
  if (variant === "ticket")
    return `<div class="surface" style="width:${w}px;background:var(--raised);border:1px solid var(--ink)">
      <div class="between" style="padding:7px 10px;border-bottom:1px solid var(--ink);font-size:10px"><span>${app}</span><span class="muted">${DATA.time}</span></div>
      <div style="padding:10px 10px 12px"><div class="sans" style="font-size:14px;font-weight:500">${sum}</div><div class="sans muted" style="font-size:12px;margin-top:2px">${body}</div></div>
      <div class="row" style="border-top:1px solid var(--ink);font-size:10px"><span style="flex:1;text-align:center;padding:7px">DISCONNECT</span><span style="width:1px;align-self:stretch;background:var(--ink)"></span><span style="flex:1;text-align:center;padding:7px">DISMISS</span></div></div>`;
  if (variant === "strip")
    return `<div class="surface" style="width:${w}px;height:32px;background:var(--raised);border:1px solid var(--ink);display:flex;align-items:center;gap:10px;padding:0 10px">
      <span class="muted" style="font-size:10px">${app}</span><span class="sans" style="font-size:13px">${sum}</span><span class="muted" style="margin-left:auto;font-size:10px">${DATA.time}</span></div>`;
  if (variant === "critical")
    return `<div class="surface" style="width:${w}px;background:var(--raised);border:1px solid var(--signal)">
      <div class="between" style="padding:7px 10px;background:var(--signal);color:var(--on-signal);font-size:10px"><span>BATTERY</span><span>CRITICAL</span></div>
      <div style="padding:10px 10px 12px"><div class="sans" style="font-size:14px;font-weight:500">5% remaining</div><div class="sans muted" style="font-size:12px;margin-top:2px">Plug in now. Suspend in 2 minutes.</div></div></div>`;
  if (variant === "stack")
    return `<div style="position:relative;width:${w}px;height:132px">
      <div style="position:absolute;left:12px;right:12px;top:16px;height:110px;border:1px solid var(--faint);background:var(--raised)"></div>
      <div style="position:absolute;left:6px;right:6px;top:8px;height:110px;border:1px solid var(--muted);background:var(--raised)"></div>
      <div style="position:absolute;left:0;right:0;top:0">${notification("ticket", { w }).replace("SURFSHARK", "SURFSHARK · 3")}</div></div>`;
}

// ---------- OSD ----------
function osd(variant = "ruler") {
  if (variant === "ruler")
    return `<div class="surface" style="width:300px;padding:12px 14px;background:var(--raised);border:1px solid var(--ink)">
      <div class="between" style="margin-bottom:8px"><span>VOLUME</span><span class="dots" style="font-size:26px;line-height:1">${DATA.vol}</span></div>${ticks({ w: 270, value: DATA.vol })}</div>`;
  if (variant === "dial")
    return `<div class="surface" style="width:150px;height:150px;background:var(--raised);border:1px solid var(--ink);display:grid;place-items:center;position:relative">
      ${dial({ size: 130, value: DATA.vol })}<div style="position:absolute;text-align:center"><div class="dots" style="font-size:34px;line-height:1">${DATA.vol}</div><div class="muted" style="font-size:10px;margin-top:4px">VOL</div></div></div>`;
  if (variant === "numeral")
    return `<div class="surface" style="width:220px;padding:10px 14px 14px;background:var(--raised);border:1px solid var(--ink)">
      <div class="between"><span class="muted">VOL</span><span class="muted">0–100</span></div><div class="dots" style="font-size:96px;line-height:.9">${DATA.vol}</div></div>`;
}

// ---------- window frames ----------
function windowFrame(variant = "border", { w = 520, h = 300, title = "ghostty", ws = 3, active = true, body = "" } = {}) {
  const inner = body || `<div style="padding:14px 16px;font-family:'Geist Mono';font-size:12px;line-height:1.7;text-transform:none;letter-spacing:0"><span class="muted">user@datum</span> <span style="color:var(--signal)">~/datum</span><br>❯ scripts/doctor.sh<br>RESULT: OK<br>❯ <span style="background:var(--ink);color:var(--paper)">&nbsp;</span></div>`;
  const bc = active ? "var(--ink)" : "var(--faint)";
  if (variant === "border")
    return `<div class="surface" style="width:${w}px;height:${h}px;background:var(--raised);border:1px solid ${bc};border-radius:4px;overflow:hidden">${inner}</div>`;
  if (variant === "stripes") {
    // classic Mac pinstripe title bar, needs the Quickshell overlay (hyprbars draws only solid colors)
    const stripes = active ? "repeating-linear-gradient(to bottom, var(--ink) 0 1px, transparent 1px 3px)" : "none";
    return `<div class="surface" style="width:${w}px;height:${h}px;background:var(--raised);border:1px solid ${bc};overflow:hidden">
      <div style="height:20px;border-bottom:1px solid ${bc};display:flex;align-items:center;gap:8px;padding:0 6px">
        <span style="width:11px;height:11px;border:1px solid ${bc};background:var(--raised)"></span>
        <span style="flex:1;height:11px;background:${stripes}"></span><span class="sans" style="font-size:12px;font-weight:500;padding:0 6px;color:${active ? "var(--ink)" : "var(--muted)"}">${title}</span><span style="flex:1;height:11px;background:${stripes}"></span>
        <span style="width:11px;height:11px;border:1px solid ${bc};background:var(--raised)"></span></div>${inner}</div>`;
  }
  if (variant === "tab")
    return `<div style="position:relative;width:${w}px;height:${h + 20}px">
      <div class="surface row" style="position:absolute;left:0;top:0;height:20px;padding:0 8px;gap:8px;font-size:10px;background:${active ? "var(--ink)" : "transparent"};color:${active ? "var(--paper)" : "var(--muted)"};border:1px solid ${bc};border-bottom:0;border-radius:2px 2px 0 0">${pad2(ws)} / ${title.toUpperCase()}</div>
      <div style="position:absolute;top:20px">${windowFrame("border", { w, h, active, body })}</div></div>`;
  if (variant === "solid")
    return `<div class="surface" style="width:${w}px;height:${h}px;background:var(--raised);border:1px solid ${bc};overflow:hidden">
      <div class="between" style="height:22px;padding:0 8px;background:${active ? "var(--ink)" : "var(--raised)"};color:${active ? "var(--paper)" : "var(--muted)"};border-bottom:1px solid ${bc};font-size:10px"><span>${pad2(ws)} · ${title.toUpperCase()}</span><span>✕</span></div>${inner}</div>`;
}

// ---------- widgets ----------
function clockWidget({ w = 460, size = 150 } = {}) {
  return `<div style="width:${w}px"><div class="between muted" style="margin-bottom:10px"><span>TIME</span><span>${DATA.tz}</span></div><div class="rule"></div>
    <div class="sans" style="font-weight:500;font-size:${size}px;line-height:.86;letter-spacing:-.045em;margin:16px 0 18px">${DATA.time}</div><div class="rule"></div>
    <div style="display:grid;grid-template-columns:repeat(3,1fr);margin-top:10px"><div class="meta"><span>DAY</span><span>THURSDAY</span></div><div class="meta"><span>DATE</span><span>24 DEC 2026</span></div><div class="meta"><span>UPTIME</span><span>${DATA.uptime}</span></div></div></div>`;
}

function readoutWidget({ w = 360 } = {}) {
  const row = (k, v, mode = "fill", unit = "") => `<div style="display:grid;grid-template-columns:52px 1fr 58px;gap:10px;align-items:end;margin-bottom:12px"><span class="muted">${k}</span>${ticks({ w: w - 140, value: v, mode })}<span class="dots" style="text-align:right;font-size:22px;line-height:1">${v}${unit}</span></div>`;
  return `<div style="width:${w}px"><div class="between" style="margin-bottom:8px"><span>SYSTEM</span><span class="muted">${DATA.kernel.toUpperCase()}</span></div><div class="rule" style="margin-bottom:14px"></div>
    ${row("CPU", DATA.cpu)}${row("MEM", DATA.mem)}${row("TEMP", DATA.temp, "mark", "°")}</div>`;
}

function mediaWidget({ w = 360 } = {}) {
  return `<div style="width:${w}px"><div class="between" style="margin-bottom:8px"><span>NOW PLAYING</span><span class="muted">${DATA.pos} / ${DATA.len}</span></div><div class="rule" style="margin-bottom:10px"></div>
    <div class="sans" style="font-size:19px;font-weight:500">${DATA.track}</div><div class="sans muted" style="font-size:13px;margin:2px 0 12px">${DATA.artist}</div>
    ${barcode({ n: 70, h: 44, levels: true })}<div class="between muted" style="margin-top:8px"><span>PREV</span><span style="color:var(--ink)">❚❚ PAUSE</span><span>NEXT</span></div></div>`;
}

function calendarWidget({ w = 300 } = {}) {
  // December 2026 starts on a Tuesday
  let cells = "";
  const lead = 1, days = 31;
  for (let i = 0; i < lead; i++) cells += "<span></span>";
  for (let d = 1; d <= days; d++) cells += `<span class="cell ${d === 24 ? "a" : ""}" style="min-width:0;height:24px;${d < 24 ? "color:var(--muted)" : ""}">${pad2(d)}</span>`;
  return `<div style="width:${w}px"><div class="between" style="margin-bottom:8px"><span>DECEMBER 2026</span><span class="muted">WEEK 52</span></div><div class="rule" style="margin-bottom:8px"></div>
    <div style="display:grid;grid-template-columns:repeat(7,1fr);gap:2px;text-align:center"><span class="muted">M</span><span class="muted">T</span><span class="muted">W</span><span class="muted">T</span><span class="muted">F</span><span class="muted">S</span><span class="muted">S</span>${cells}</div></div>`;
}

// Day progress as hatch lines that lean over time, after the "Change over time" card.
function dayWidget({ w = 300, h = 120, progress = 0.54 } = {}) {
  let s = ""; const n = 48;
  for (let i = 0; i < n; i++) {
    const x = 4 + i * (w - 8) / n, t = i / n, lean = t < progress ? 10 : 0;
    s += `<line x1="${x}" y1="${h - 10}" x2="${x + lean}" y2="18" stroke="${t < progress ? "var(--ink)" : "var(--faint)"}"/>`;
  }
  return `<div style="width:${w}px"><div class="between" style="margin-bottom:6px"><span>DAY</span><span class="muted">${Math.round(progress * 100)}%</span></div><svg width="${w}" height="${h}">${s}</svg></div>`;
}

// ---------- panels ----------
function networkPanel() {
  const rows = [["WLAN0", "CONNECTED", true], ["ETH", "CONNECTED", true], ["TAILSCALE0", "UP", true], ["INCUSBR0", "BRIDGE", false]];
  return card("PANEL / NETWORK", `<div style="display:grid;gap:0">${rows.map(([n, s, on]) => `<div class="between" style="height:28px;border-bottom:1px solid var(--faint)"><span>${n}</span><span class="row" style="gap:8px"><span class="muted">${s}</span><span class="cell ${on ? "i" : "b"}" style="height:18px;min-width:34px">${on ? "ON" : "OFF"}</span></span></div>`).join("")}</div>
    <div class="between" style="margin-top:10px"><span class="muted">SIGNAL</span>${ticks({ w: 160, value: 72, mode: "mark" })}</div>`, { w: 320, right: DATA.time });
}

function audioPanel() {
  const row = (n, v, sel) => `<div style="margin-bottom:12px"><div class="between" style="margin-bottom:4px"><span>${sel ? "▶ " : ""}${n}</span><span class="dots" style="font-size:18px">${v}</span></div>${ticks({ w: 296, value: v })}</div>`;
  return card("PANEL / AUDIO", `${row("SPEAKERS · JAMESDSP", DATA.vol, true)}${row("CHROME", 64)}${row("SPOTIFY", 80)}<div class="rule f" style="margin:4px 0 8px"></div><div class="between"><span class="muted">INPUT</span><span>ANDROID MIC</span></div>`, { w: 320, right: "3 STREAMS" });
}

function powerMenu() {
  return `<div class="surface" style="width:300px;padding:16px 18px;background:var(--raised);border:1px solid var(--ink)">
    <div class="row" style="gap:12px;margin-bottom:12px"><span style="flex:1;border-top:2px dashed var(--ink)"></span><span>SESSION</span><span style="flex:1;border-top:2px dashed var(--ink)"></span></div>
    ${menuList(["LOCK", "SUSPEND", "LOG OUT", "SWITCH TO PLASMA", "-", ["REBOOT", "↵↵"], ["SHUT DOWN", "↵↵"]], 0, { w: 264, size: 12 })}
    <div class="rule" style="margin:10px 0 8px"></div>${legend([["SELECT", "▲ ▼"], ["CONFIRM", "↵"]])}</div>`;
}

function trayMenu() {
  return `<div class="surface" style="width:220px;background:var(--raised);border:1px solid var(--ink);padding:6px 0">${menuList(["KEEPASSXC", "-", "LOCK DATABASE", "PASSWORD GENERATOR", "SETTINGS", "-", "QUIT"], 2, { w: 220, size: 11 })}</div>`;
}

// ---------- lock screens ----------
function lockScreen(variant = "poster") {
  if (variant === "poster")
    return `<div class="surface" style="width:1920px;height:1080px;padding:40px 56px">
      <div class="between"><span>${DATA.host.toUpperCase()}</span><span>${DATA.user.toUpperCase()}</span><span>${DATA.tz}</span><span style="font-weight:500">LOCKED</span></div>
      <div class="rule" style="margin-top:10px"></div>
      <div style="display:grid;grid-template-columns:320px 320px 1fr;margin-top:18px"><div class="meta"><span>DATE</span><span>${DATA.dateLong}</span></div><div class="meta"><span>UPTIME</span><span>${DATA.uptime}</span></div><div class="meta"><span>BATTERY</span><span>${DATA.bat}% · ${DATA.batState}</span></div></div>
      <div class="sans" style="position:absolute;right:48px;bottom:150px;font-weight:500;font-size:500px;line-height:.78;letter-spacing:-.055em;text-align:right">12<br>52</div>
      <div style="position:absolute;left:56px;top:300px">${mediaWidget({ w: 360 })}</div>
      <div style="position:absolute;left:56px;right:56px;bottom:40px">
        <div style="display:grid;grid-template-columns:220px 1fr auto;align-items:center;padding:20px 0;border-top:2px solid var(--ink);border-bottom:1px solid var(--ink);font-size:15px"><span>PASSWORD ▶</span><span class="row" style="gap:6px">${"<i style='width:14px;height:20px;background:var(--ink)'></i>".repeat(7)}<i style="width:10px;height:20px;background:var(--signal)"></i></span><span class="muted">CAPS OFF · US</span></div>
        <div class="between" style="padding-top:12px">${legend([["UNLOCK", "↵"], ["SUSPEND", "CTRL S"]])}<span class="muted">${DATA.kernel.toUpperCase()}</span></div></div></div>`;
  if (variant === "terrain")
    return `<div class="surface" style="width:1920px;height:1080px">
      <div style="position:absolute;left:50%;top:120px;transform:translateX(-50%)">${terrain({ w: 820, h: 620, seed: 9 })}</div>
      <div style="position:absolute;left:0;right:0;top:56px;text-align:center"><div class="sans" style="font-weight:500;font-size:64px;letter-spacing:-.03em">${DATA.time}</div><div class="muted" style="margin-top:6px">${DATA.dateLong}</div></div>
      <div style="position:absolute;left:50%;bottom:120px;transform:translateX(-50%);width:420px">
        <div class="between" style="margin-bottom:10px"><span>${DATA.user.toUpperCase()}</span><span class="muted">${DATA.host.toUpperCase()}</span></div>
        <div class="row" style="gap:6px;height:44px;padding:0 14px;border:1px solid var(--ink)">${"<i style='width:10px;height:16px;background:var(--ink)'></i>".repeat(7)}<i style="width:8px;height:16px;background:var(--signal)"></i><span class="muted" style="margin-left:auto">↵</span></div></div>
      <div class="between muted" style="position:absolute;left:56px;right:56px;bottom:36px"><span>BAT ${DATA.bat}</span><span>${DATA.tz}</span></div></div>`;
  if (variant === "center")
    return `<div class="surface" style="width:1920px;height:1080px;display:grid;place-items:center">
      <div style="text-align:center"><div class="sans" style="font-weight:500;font-size:180px;line-height:1;letter-spacing:-.05em">${DATA.time}</div><div class="muted" style="margin:10px 0 48px">${DATA.dateLong}</div>
      <div class="row" style="gap:6px;width:360px;height:40px;margin:0 auto;padding:0 12px;border:1px solid var(--ink)">${"<i style='width:9px;height:14px;background:var(--ink)'></i>".repeat(7)}<span class="muted" style="margin-left:auto">${DATA.user.toUpperCase()}</span></div></div></div>`;
}

// ---------- wallpaper ----------
function wallpaper(variant = "numeral", ws = 3) {
  if (variant === "numeral")
    return `<div class="sans" style="position:absolute;right:40px;bottom:-160px;font-weight:500;font-size:820px;line-height:1;letter-spacing:-.04em;color:transparent;-webkit-text-stroke:1.5px var(--faint)">${pad2(ws)}</div>`;
  if (variant === "terrain")
    return `<div style="position:absolute;right:80px;bottom:60px;opacity:.5">${terrain({ w: 700, h: 540, seed: 4 })}</div>`;
  return "";
}

// ---------- helpers for boards ----------
function scaled(html, scale, mode) {
  return `<div class="screen-wrap" style="width:${1920 * scale}px;height:${1080 * scale}px"><div class="screen ${mode}" style="transform:scale(${scale})">${html}</div></div>`;
}
function swatch(html, mode, { pad = 16, bg = true, w = null, h = null } = {}) {
  return `<div class="frame surface ${mode}" style="padding:${pad}px;${w ? `width:${w}px;` : ""}${h ? `height:${h}px;` : ""}${bg ? "" : "background:transparent"}">${html}</div>`;
}
function board({ code, title, lede, cols, variants }) {
  return `<div class="board"><div class="bhead"><span>DATUM / COMPONENT ${code}</span><span>LIGHT + DARK</span><span>${title.toUpperCase()}</span><span>REV 0.2</span></div>
    <h1>${title}</h1><div class="lede">${lede}</div>
    <div class="variants" style="grid-template-columns:${cols}">${variants.map((v) => `<div class="variant"><div class="vt"><span>${v.name}</span><span class="${v.verdict.startsWith("PICK") ? "pick" : v.verdict === "REJECT" ? "reject" : ""}">${v.verdict}</span></div>${v.html}<div class="note">${v.note}</div></div>`).join("")}</div></div>`;
}
