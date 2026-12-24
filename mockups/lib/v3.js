// DATUM v3 proposal: frames and tiles.
// Review of 2026-12-24 against six references (stamp sheet, state icons,
// flight instrument panel, Monorama tickets, LCD pedal tiles, specimen cards).
// Every reference is built from framed cells. v3 adds that primitive and
// rebuilds the desktop, icons, states and Settings on it.
// Same tokens as datum.css. Real data from this machine only.

const V = {
  ...DATA,
  disk: 70, diskUsed: "306G", diskSize: "477G", swap: "1.4G", load: "1.96", cores: 12,
  memUsed: "8.6G", memSize: "22.9G", vol: 23,
};

// ---------- tile primitive ----------
// idx: index in the top border, like the specimen cards (001).
// crop: corner crop marks inside the body. stub: tear-off column (ticket).
function tile({ idx = "", title = "", right = "", body = "", w = 300, h = null, crop = false, inverse = false, stub = null, pad = 16, head = true } = {}) {
  const corners = crop ? ["tl", "tr", "bl", "br"].map((c) => `<i class="crop ${c}"></i>`).join("") : "";
  const hd = head && (title || right) ? `<div class="t-head${inverse ? " inv" : ""}"><span>${title}</span><span class="${inverse ? "" : "muted"}">${right}</span></div>` : "";
  const main = `<div class="t-main">${hd}<div class="t-body" style="padding:${pad}px">${corners}${body}</div></div>`;
  const st = stub ? `<div class="t-stub">${stub.map(([k, v]) => `<div class="t-col"><span class="v">${v}</span><span class="k">${k}</span></div>`).join("")}</div>` : "";
  return `<div class="tile" style="width:${w}px;${h ? `height:${h}px;` : ""}">${idx ? `<span class="t-idx">${idx}</span>` : ""}${main}${st}</div>`;
}

// Big readout: number, unit, caption. Scale contrast in one block.
function readout(k, v, unit = "", { size = 44, dots = false } = {}) {
  return `<div><div class="t-k">☰ ${k}</div><div class="row" style="align-items:flex-start;gap:6px;margin-top:6px">
    <span class="${dots ? "dots" : "num"}" style="font-size:${size}px;line-height:1">${v}</span><span class="muted" style="font-size:11px;margin-top:4px">${unit}</span></div></div>`;
}

// Round gauge with numbered scale, after the airspeed dial. The value is real.
function gauge({ size = 180, value = 50, max = 100, labels = [0, 20, 40, 60, 80, 100], unit = "", caption = "" } = {}) {
  const c = size / 2, R = c - 6; let s = "";
  const a0 = -Math.PI * 1.25, span = Math.PI * 1.5;
  for (let i = 0; i <= 50; i++) {
    const a = a0 + span * i / 50, on = i / 50 <= value / max, big = i % 10 === 0;
    const r1 = R - (big ? 10 : 5);
    s += `<line x1="${c + Math.cos(a) * r1}" y1="${c + Math.sin(a) * r1}" x2="${c + Math.cos(a) * R}" y2="${c + Math.sin(a) * R}" stroke="${on ? "var(--ink)" : "var(--faint)"}" stroke-width="${big ? 2 : 1.4}" stroke-linecap="square"/>`;
  }
  labels.forEach((l, i) => {
    const a = a0 + span * i / (labels.length - 1);
    s += `<text x="${c + Math.cos(a) * (R - 24)}" y="${c + Math.sin(a) * (R - 24) + 3.5}" text-anchor="middle" font-size="10" fill="var(--muted)" font-family="Geist Mono">${l}</text>`;
  });
  const av = a0 + span * value / max;
  s += `<line x1="${c}" y1="${c}" x2="${c + Math.cos(av) * (R - 14)}" y2="${c + Math.sin(av) * (R - 14)}" stroke="var(--ink)" stroke-width="2"/>`; // ink: the red fill on this surface is the calendar day
  s += `<rect x="${c - 3}" y="${c - 3}" width="6" height="6" fill="var(--ink)" transform="rotate(45 ${c} ${c})"/>`;
  s += `<text x="${c}" y="${c + 30}" text-anchor="middle" font-size="10" fill="var(--ink)" font-family="Geist Mono" letter-spacing=".5">${caption}</text>`;
  return `<svg width="${size}" height="${size}">${s}</svg>`;
}

// ---------- 1-bit pixel icons (12 x 12, drawn on the LCD grid) ----------
const PIX = {
  wifi: ["............", "..########..", ".#........#.", "#..######..#", "..#......#..", ".#..####..#.", "...#....#...", "....####....", "............", ".....##.....", ".....##.....", "............"],
  eth: ["............", "..########..", "..#......#..", "..#.#..#.#..", "..#.#..#.#..", "..#......#..", "..########..", ".....##.....", ".....##.....", "..########..", "............", "............"],
  vol: ["............", ".....#......", "....##...#..", "...###....#.", "####.#..#.#.", "#..#.#..#..#", "#..#.#..#..#", "####.#..#.#.", "...###....#.", "....##...#..", ".....#......", "............"],
  mute: ["............", ".....#......", "....##......", "...###......", "####.#.#...#", "#..#.#..#.#.", "#..#.#...#..", "####.#..#.#.", "...###.#...#", "....##......", ".....#......", "............"],
  bat: ["............", "............", "##########..", "#........#..", "#.######.###", "#.######.#.#", "#.######.#.#", "#.######.###", "#........#..", "##########..", "............", "............"],
  bt: ["....##......", "....#.#.....", "....#..#....", "#...#...#...", ".#..#..#....", "..#.#.#.....", "..#.#.#.....", ".#..#..#....", "#...#...#...", "....#..#....", "....#.#.....", "....##......"],
  lock: ["............", "....####....", "...#....#...", "...#....#...", "...#....#...", "..########..", "..#......#..", "..#..##..#..", "..#..##..#..", "..#......#..", "..########..", "............"],
  power: ["............", ".....##.....", "..#..##..#..", ".#...##...#.", "#....##....#", "#..........#", "#..........#", "#..........#", ".#........#.", "..#......#..", "...######...", "............"],
  search: ["............", "..####......", ".#....#.....", "#......#....", "#......#....", "#......#....", ".#....#.....", "..####.#....", ".......##...", "........##..", ".........##.", "............"],
  bell: ["............", ".....##.....", "...######...", "..#......#..", "..#......#..", "..#......#..", "..#......#..", ".#........#.", "############", "............", ".....##.....", "............"],
  down: ["............", ".....##.....", ".....##.....", ".....##.....", ".....##.....", "..#..##..#..", "...#.##.#...", "....####....", ".....##.....", "............", ".##########.", "............"],
  clock: ["............", "...######...", "..#......#..", ".#...#....#.", ".#...#....#.", ".#...#....#.", ".#...####.#.", ".#........#.", ".#........#.", "..#......#..", "...######...", "............"],
  check: ["............", "............", "...........#", "..........#.", ".........#..", "#.......#...", ".#.....#....", "..#...#.....", "...#.#......", "....#.......", "............", "............"],
  cross: ["............", ".#........#.", "..#......#..", "...#....#...", "....#..#....", ".....##.....", ".....##.....", "....#..#....", "...#....#...", "..#......#..", ".#........#.", "............"],
  mic: ["............", ".....##.....", "....#..#....", "....#..#....", "....#..#....", "..#.#..#.#..", "..#..##..#..", "...#....#...", "....####....", ".....##.....", "...######...", "............"],
  moon: ["............", "....####....", "...##.......", "..##........", "..#.........", "..#.........", "..#.........", "..##.......#", "...##....##.", "....#####...", "............", "............"],
};
function pix(name, { px = 1, color = "var(--ink)" } = {}) {
  const g = PIX[name]; let s = "";
  g.forEach((row, y) => [...row].forEach((ch, x) => { if (ch === "#") s += `<rect x="${x}" y="${y}" width="1" height="1"/>`; }));
  return `<svg width="${12 * px}" height="${12 * px}" viewBox="0 0 12 12" shape-rendering="crispEdges" fill="${color}" style="display:block">${s}</svg>`;
}

// ---------- stroke icon set (16 px, 1.5 stroke, square caps) ----------
const STROKE = {
  wifi: '<path d="M2 6.5a8.5 8.5 0 0 1 12 0M4.2 8.8a5.4 5.4 0 0 1 7.6 0M6.4 11a2.3 2.3 0 0 1 3.2 0"/><rect x="7.25" y="12.6" width="1.5" height="1.5" fill="currentColor" stroke="none"/>',
  eth: '<rect x="3" y="2.5" width="10" height="7"/><path d="M8 9.5v3M3 13.5h10M6 5v2M10 5v2"/>',
  vol: '<path d="M2.5 6h2.5l3.5-3v10l-3.5-3H2.5z"/><path d="M11 5.5a3.5 3.5 0 0 1 0 5M12.8 3.5a6.3 6.3 0 0 1 0 9"/>',
  mute: '<path d="M2.5 6h2.5l3.5-3v10l-3.5-3H2.5z"/><path d="M11 6l3.5 4M14.5 6L11 10"/>',
  bat: '<rect x="1.5" y="4.5" width="11" height="7"/><path d="M14 7v2"/><rect x="3.5" y="6.5" width="7" height="3" fill="currentColor" stroke="none"/>',
  bt: '<path d="M4.5 5l7 6-3.5 3V2l3.5 3-7 6"/>',
  lock: '<rect x="3" y="7" width="10" height="7"/><path d="M5 7V5a3 3 0 0 1 6 0v2"/>',
  power: '<path d="M8 1.8v6"/><path d="M4.6 4.2a5.2 5.2 0 1 0 6.8 0"/>',
  search: '<circle cx="6.8" cy="6.8" r="4.3"/><path d="M10 10l4 4"/>',
  bell: '<path d="M3.5 11.5V7a4.5 4.5 0 0 1 9 0v4.5M2 11.5h12M6.5 14h3"/>',
  down: '<path d="M8 2v8M4.5 7L8 10.5 11.5 7M2.5 13.5h11"/>',
  clock: '<circle cx="8" cy="8" r="6"/><path d="M8 4.5V8h3"/>',
  check: '<path d="M2.5 8.5l3.5 3.5 7.5-8"/>',
  cross: '<path d="M3.5 3.5l9 9M12.5 3.5l-9 9"/>',
  mic: '<rect x="5.5" y="1.8" width="5" height="8" rx="2.5"/><path d="M3 8a5 5 0 0 0 10 0M8 13v1.8"/>',
  moon: '<path d="M12.5 10.5A5.5 5.5 0 0 1 5.5 3.5a5.5 5.5 0 1 0 7 7z"/>',
};
const sicon = (k, size = 16) => `<svg width="${size}" height="${size}" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="square" style="display:block;color:var(--ink)">${STROKE[k]}</svg>`;

// ---------- the v3 bar: same layout, 1-bit tray ----------
function barV3({ ws = 3, title = "ghostty — ~/Projects/personal/desktop/datum", icons = "pix" } = {}) {
  const ic = (n) => icons === "pix" ? pix(n) : sicon(n, 14);
  const tr = `<span class="row" style="gap:12px">${ic("lock")}<span style="position:relative">${ic("bell")}<i style="position:absolute;right:-3px;top:-2px;width:4px;height:4px;background:var(--signal)"></i></span>${ic("bt")}</span>`;
  const st = `<span class="row" style="gap:6px">${ic("wifi")}<span>WLAN0</span></span><span class="row" style="gap:6px">${ic("vol")}<span>${V.vol}</span></span><span class="row" style="gap:6px">${ic("bat")}<span>${V.bat}</span></span>`;
  return `<div class="surface" style="width:1920px;height:32px;border-bottom:1px solid var(--ink);display:grid;grid-template-columns:1fr auto 1fr;align-items:center;padding:0 16px">
    <div class="row" style="gap:14px">${mark}<span style="font-weight:500">DATUM</span>${sep}${workspaces("cells")}</div>
    <div class="row" style="gap:10px;align-items:baseline"><span class="muted">WIN</span><span class="sans" style="font-size:12px">${title}</span></div>
    <div class="row" style="gap:16px;justify-content:flex-end">${tr}${sep}${st}${sep}<span class="kv"><span>${V.day}</span><span>${V.date}</span></span><span style="font-weight:500">${V.time}</span></div></div>`;
}

// ---------- tiles used on the desktop ----------
const T = {
  clock: (w = 560) => tile({ idx: "001", title: "TIME", right: V.tz, w, crop: true, pad: 20, body: `
    <div class="num" style="font-size:150px;line-height:.86;letter-spacing:-.045em;margin:6px 0 18px">${V.time}</div>
    <div style="display:grid;grid-template-columns:repeat(3,1fr);border-top:1px solid var(--ink);padding-top:10px">
      <div class="meta"><span>DAY</span><span>THURSDAY</span></div><div class="meta"><span>DATE</span><span>24 DEC 2026</span></div><div class="meta"><span>UPTIME</span><span>${V.uptime}</span></div></div>` }),
  gauges: (w = 560) => tile({ idx: "002", title: "SYSTEM", right: V.kernel.toUpperCase(), w, pad: 12, body: `
    <div style="display:grid;grid-template-columns:1fr 1fr;justify-items:center">
      ${gauge({ size: 200, value: V.cpu, labels: [0, 20, 40, 60, 80, 100], caption: "CPU %" })}
      ${gauge({ size: 200, value: V.temp, max: 100, labels: [0, 20, 40, 60, 80, 100], caption: "TEMP °C" })}</div>` }),
  stats: (w = 560) => tile({ idx: "003", title: "MEMORY AND DISK", right: `${V.cores} CORES`, w, pad: 16, body: `
    <div style="display:grid;grid-template-columns:1fr 1fr;gap:18px 20px">
      ${readout("CPU", V.cpu, "%", { size: 46 })}${readout("MEM", V.mem, "%", { size: 46 })}
      <div style="grid-column:1/-1;border-top:1px solid var(--faint)"></div>
      ${readout("DISK /", V.disk, `% · ${V.diskUsed} / ${V.diskSize}`, { size: 46 })}${readout("LOAD", V.load, "1 MIN", { size: 46 })}</div>` }),
  media: (w = 560) => tile({ idx: "004", title: "NOW PLAYING", right: `${V.pos} / ${V.len}`, w, pad: 16,
    stub: [["TRACK", "GRAMA GRASS"], ["POS", V.pos], ["LEN", V.len], ["VOL", V.vol]], body: `
    <div class="sans" style="font-size:30px;font-weight:500;letter-spacing:-.02em;line-height:1">${V.track}</div>
    <div class="sans muted" style="font-size:13px;margin:4px 0 14px">${V.artist}</div>
    ${barcode({ n: 64, h: 40, levels: true })}
    <div class="between muted" style="margin-top:10px"><span>PREV</span><span style="color:var(--ink)">▮▮ PAUSE</span><span>NEXT</span></div>` }),
  month: (w = 1144) => tile({ idx: "006", title: "DECEMBER 2026", right: "WEEK 52", w, pad: 14, body: `
    <div style="display:grid;grid-template-columns:repeat(31,1fr);gap:4px">${Array.from({ length: 31 }, (_, i) => {
      const d = i + 1, dow = "TWTFSSM"[i % 7], today = d === 24, past = d < 24;
      return `<div style="display:grid;justify-items:center;gap:6px;font-size:10px"><span class="muted">${dow}</span>
        <span style="width:28px;height:28px;display:flex;align-items:center;justify-content:center;font-size:11px;${today ? "background:var(--signal);color:var(--on-signal);" : past ? "color:var(--muted);" : "border:1px solid var(--faint);"}">${pad2(d)}</span></div>`;
    }).join("")}</div>` }),
  numeral: (ws = 3, w = 560, h = 520) => tile({ idx: "005", title: "WORKSPACE", right: "4 OPEN", w, h, pad: 0, body: `
    <div style="position:relative;height:${h - 33}px;overflow:hidden">
      <div class="num" style="position:absolute;left:-14px;bottom:-70px;font-size:560px;line-height:1;letter-spacing:-.06em">${pad2(ws)}</div>
      <div style="position:absolute;right:14px;top:14px;writing-mode:vertical-rl;font-size:10px" class="muted">ZEN · GHOSTTY · DISCORD · DOLPHIN</div></div>` }),
};

// ---------- desktops ----------
const G = 24; // gutter between tiles
function deskA(ws = 3) {
  // A / TILE GRID: two tile columns on the left, solid numeral tile on the right.
  return `<div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    <div style="position:absolute;left:48px;top:72px;display:grid;grid-template-columns:560px 560px;gap:${G}px">
      <div style="display:grid;gap:${G}px">${T.clock()}${T.media()}</div>
      <div style="display:grid;gap:${G}px;align-content:start">${T.gauges()}${T.stats()}</div>
      <div style="grid-column:1/3">${T.month()}</div></div>
    <div style="position:absolute;right:48px;top:72px">${T.numeral(ws, 640, 936)}</div>
    <div style="position:absolute;left:0;top:0">${barV3({ ws })}</div></div>`;
}
function deskB(ws = 3) {
  // B / INSTRUMENT PANEL: one big framed board, readouts and dials like the flight display.
  const cell = (c) => `<div style="border-top:1px solid var(--ink);padding-top:10px">${c}</div>`;
  return `<div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    <div style="position:absolute;left:48px;top:72px;width:1180px">
      <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:28px 32px">
        <div style="grid-column:1/3"><div class="t-k">☰ TIME · ${V.tz}</div><div class="num" style="font-size:168px;line-height:.9;letter-spacing:-.045em;margin-top:8px">${V.time}</div></div>
        <div style="grid-column:3/5;display:flex;justify-content:space-around">${gauge({ size: 220, value: V.cpu, caption: "CPU %" })}${gauge({ size: 220, value: V.temp, caption: "TEMP °C" })}</div>
        ${cell(readout("DAY", "THU", "24 DEC", { size: 52 }))}${cell(readout("UPTIME", "4:11", "H:M", { size: 52 }))}
        ${cell(readout("MEMORY", V.mem, "%", { size: 52 }))}${cell(readout("DISK /", V.disk, "%", { size: 52 }))}
        ${cell(readout("VOLUME", V.vol, "%", { size: 52 }))}${cell(readout("BATTERY", V.bat, "%", { size: 52 }))}
        ${cell(readout("LOAD", V.load, "1 MIN", { size: 52 }))}${cell(readout("SWAP", V.swap, "USED", { size: 52 }))}
      </div>
      <div style="margin-top:40px">${T.media(1180)}</div></div>
    <div class="num" style="position:absolute;right:48px;bottom:40px;font-size:300px;line-height:.8;letter-spacing:-.05em">${pad2(ws)}</div>
    <div class="muted" style="position:absolute;right:52px;bottom:290px;font-size:11px">WORKSPACE</div>
    <div style="position:absolute;left:0;top:0">${barV3({ ws })}</div></div>`;
}
function deskC(ws = 3) {
  // C / STAMP SHEET: few tiles, one big glyph each, captions rotated on the edge.
  const stamp = (w, h, glyph, cap, side, { inv = false, size = 200, dots = false } = {}) => `
    <div class="tile" style="width:${w}px;height:${h}px;${inv ? "background:var(--ink);color:var(--paper);" : ""}">
      <div style="position:absolute;left:18px;top:14px;font-size:11px">${cap}</div>
      <div class="${dots ? "dots" : "num"}" style="position:absolute;left:14px;bottom:6px;font-size:${size}px;line-height:.9;letter-spacing:-.04em">${glyph}</div>
      <div style="position:absolute;right:12px;top:14px;bottom:14px;writing-mode:vertical-rl;font-size:10px;opacity:.62">${side}</div></div>`;
  return `<div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    <div style="position:absolute;left:48px;top:72px;display:grid;grid-template-columns:repeat(4,auto);gap:${G}px;align-items:start">
      ${stamp(620, 300, V.time, "TIME · " + V.tz, "THURSDAY 24 DECEMBER 2026", { size: 210 })}
      ${stamp(300, 300, pad2(ws), "WORKSPACE", "ZEN · GHOSTTY", { inv: true, size: 210 })}
      ${stamp(300, 300, V.cpu, "CPU %", V.kernel.toUpperCase(), { size: 150, dots: true })}
      ${stamp(300, 300, V.temp + "°", "TEMP", "THERMAL ZONE 0", { size: 120, dots: true })}
      <div style="grid-column:1/3">${T.media(944)}</div>
      ${stamp(300, 300, V.mem, "MEMORY %", `${V.memUsed} OF ${V.memSize}`, { size: 150, dots: true })}
      ${stamp(300, 300, V.bat, "BATTERY %", V.batState, { size: 150, dots: true })}
    </div>
    <div style="position:absolute;left:0;top:0">${barV3({ ws })}</div></div>`;
}

// ---------- state animations ----------
// Each state is one 48 px cell. Steps, not easing: the terminal feel.
function stateCell(kind, { size = 64 } = {}) {
  const S = {
    busy: `<svg width="34" height="34" viewBox="0 0 34 34" class="spin"><circle cx="17" cy="17" r="13" fill="none" stroke="var(--faint)" stroke-width="3"/><path d="M17 4a13 13 0 0 1 13 13" fill="none" stroke="var(--ink)" stroke-width="3"/></svg>`,
    waiting: `<span class="row step3" style="gap:5px">${[0, 1, 2].map((i) => `<i style="width:7px;height:7px;background:var(--ink);animation-delay:calc(var(--d, 0s) + ${i * .4}s)"></i>`).join("")}</span>`,
    connecting: `<span class="wifi-build">${pix("wifi", { px: 3 })}</span>`,
    syncing: `<span class="sweep" style="display:block;width:40px;height:16px;position:relative">${ticks({ w: 40, value: 0, mode: "fill", h: 16 }).replace(/<rect[^>]*>/, "")}<i></i></span>`,
    done: pix("check", { px: 3 }),
    error: `<span class="blink2">${pix("cross", { px: 3, color: "var(--signal)" })}</span>`,
    idle: `<i style="width:7px;height:7px;background:var(--ink);display:block"></i>`,
    recording: `<span class="row" style="gap:6px"><i class="pulse" style="width:9px;height:9px;background:var(--signal);display:block"></i><span style="font-size:10px">REC</span></span>`,
  };
  return `<div class="state" style="width:${size}px;height:${size}px">${S[kind]}</div>`;
}

// ---------- settings v3 ----------
function settingsV3(mode = "dark") {
  const u = UXv3;
  return `<div class="${mode}"><div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    <div style="position:absolute;left:0;top:0">${barV3({ ws: 3, title: "DATUM Settings" })}</div>
    <div style="position:absolute;left:240px;top:64px;width:1440px;height:984px;border:1px solid var(--ink);border-radius:4px;display:grid;grid-template-columns:250px 1fr;overflow:hidden">
      <div style="border-right:1px solid var(--ink);padding:20px 0">
        <div class="row" style="gap:10px;padding:0 16px 14px">${mark}<span style="font-weight:500">SETTINGS</span></div>
        <div style="margin:0 16px 18px;border:1px solid var(--ink);height:30px;display:flex;align-items:center;justify-content:space-between;padding:0 10px" class="sans muted"><span>Search</span><span>/</span></div>
        ${[["LOOK", ["Appearance"]], ["DEVICES", ["Displays", "Brightness and night", "Sound", "Input"]], ["CONNECT", ["Network", "Bluetooth"]], ["SYSTEM", ["Notifications", "Power", "Shortcuts", "Default apps", "Startup", "About"]]].map(([g, items], gi) =>
          `<div class="muted" style="font-size:10px;padding:14px 16px 6px">${pad2(gi + 1)} ${g}</div>${items.map((p) => `<div class="sans" style="font-size:14px;padding:6px 16px;${p === "Power" ? "background:var(--ink);color:var(--paper);" : ""}">${p}</div>`).join("")}`).join("")}
      </div>
      <div style="position:relative">
        <div style="padding:40px 64px 0;width:850px">
          ${u.ticket("Power", "When the screen dims, locks and turns off, and when the battery warns you.", [["BATTERY", "98 %"], ["STATE", "NOT CHARGING"], ["PROFILE", "PERFORMANCE"], ["LOCK", "5 MIN"]])}
          ${u.group("01", "WHEN IDLE", "VIDEO AND CALLS PAUSE THESE", [
            UX.row("Dim the screen", UX.chips(["NEVER", "2", "4:30", "10", "15", "30 MIN"], "4:30")),
            UX.row("Lock", UX.chips(["NEVER", "2", "5", "10", "15", "30 MIN"], "5"), { focus: true }),
            UX.row("Turn screens off", UX.chips(["NEVER", "2", "5:30", "10", "15", "30 MIN"], "5:30")),
            UX.row("Sleep", UX.chips(["NEVER", "15", "30", "60 MIN"], "NEVER"), { hint: "Closing the lid and the session menu still put the laptop to sleep." })])}
          ${u.group("02", "BATTERY", "98 % · NOT CHARGING", [
            UX.row("Warn when low", UX.chips(["10", "15", "20", "25 %"], "15")),
            UX.row("Warn when critical", UX.chips(["3", "5", "8 %"], "5"))])}
          ${u.group("03", "SYSTEM", "", [
            UX.row("Power profile", UX.chips(["SAVER", "BALANCED", "PERFORMANCE"], "PERFORMANCE"), { hint: "Shared with Plasma." })])}
        </div>
        <div style="position:absolute;left:0;right:0;bottom:0;height:46px;border-top:1px solid var(--ink);display:flex;align-items:center;justify-content:space-between;padding:0 40px">
          <span class="row" style="gap:10px"><i style="width:6px;height:6px;background:var(--signal)"></i><span class="sans" style="font-size:13px">Lock after 5 min · saved</span></span>
          <span class="row" style="gap:16px">${UX.button("UNDO")}<span class="muted" style="font-size:10px">TAB ROW · ← → CHANGE · SPACE SWITCH</span></span></div>
      </div></div></div></div>`;
}
const UXv3 = {
  // Page header as a ticket: title and summary left, live values on a tear-off stub.
  ticket(title, summary, stub) {
    return `<div class="tile" style="width:100%;margin-bottom:28px"><div class="t-main" style="padding:22px 24px">
      <div class="num" style="font-size:56px;line-height:1;letter-spacing:-.03em">${title}</div>
      <div class="sans muted" style="font-size:14px;margin-top:10px;line-height:1.45;max-width:440px">${summary}</div></div>
      <div class="t-stub">${stub.map(([k, v]) => `<div class="t-col"><span class="v">${v}</span><span class="k">${k}</span></div>`).join("")}</div></div>`;
  },
  // Section as a framed group with an index in the border.
  group(idx, name, right, rows) {
    return `<div class="tile" style="width:100%;margin-bottom:26px"><span class="t-idx">${idx}</span><div class="t-main">
      <div class="t-head"><span>${name}</span><span class="muted">${right}</span></div>
      <div style="padding:2px 16px 4px">${rows.join("")}</div></div></div>`;
  },
};

// ---------- display face candidates ----------
const FACES = [
  ["GEIST 500", "Geist", 500, "Current. Clean, neutral. No voice of its own."],
  ["SPACE GROTESK 500", "Space Grotesk", 500, "Quirky terminals on 2, 3, 5. Close to the flight panel in ref 3."],
  ["MARTIAN MONO 400", "Martian Mono", 400, "Wide mono with flat sides. Reads as an instrument."],
  ["SOMETYPE MONO 500", "Sometype Mono", 500, "Monorama-like cuts on 4 and 2. Closest to ref 4 that is OFL."],
  ["BIG SHOULDERS STENCIL", "Big Shoulders Stencil Display", 700, "Stencil, condensed. Strong on the lock screen, too loud for a clock you see all day."],
  ["DOTO 900", "Doto", 900, "Already used for read-outs. Too soft at poster size."],
];
