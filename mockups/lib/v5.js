// v5 proposal: bar variants over black and over a wallpaper, and the desktop
// widgets over a wallpaper. One board, so the comparison is side by side.
const I = "file:///usr/share/icons/hicolor/";
const APP = { Zen: I + "128x128/apps/zen-browser.png", Discord: I + "scalable/apps/discord.svg", Ghostty: I + "128x128/apps/com.mitchellh.ghostty.png",
  XPipe: I + "scalable/apps/xpipe.svg", Steam: I + "256x256/apps/steam.png", Spotify: I + "128x128/apps/spotify.png" };
const ws = [[1, ["Zen", "Discord", "Steam"]], [2, ["Ghostty", "XPipe"]], [3, []], [4, []], [5, ["Discord"]], [6, []], [7, []], [8, []], [9, ["XPipe"]]];
const CUR = 5;
const tray = `<svg viewBox="0 0 40 40"><path d="M6 22a16 16 0 0 1 28 0M11 27a10 10 0 0 1 18 0M16 32a4 4 0 0 1 8 0"/></svg>
<svg viewBox="0 0 40 40"><path d="M8 16v8h6l8 7V9l-8 7zM27 15a8 8 0 0 1 0 10M31 11a14 14 0 0 1 0 18"/></svg>
<svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="7"/><path d="M20 4v5M20 31v5M4 20h5M31 20h5M9 9l3 3M28 28l3 3M31 9l-3 3M12 28l-3 3"/></svg>
<svg viewBox="0 0 40 40"><rect x="6" y="13" width="24" height="14"/><rect x="9" y="16" width="14" height="8" fill="currentColor"/><path d="M32 17v6"/></svg>`;

// A: strip. Numbers, current lit. Apps as ink marks (one per app, a filled square), tray icons in ink.
const barA = () => `<div class="bar strip">${ws.map(([n, a]) => `<span class="w${n === CUR ? " on" : ""}"><b>${n}</b>${a.map(() => "<i></i>").join("")}</span>`).join("")}
  <span class="sp"></span><span class="ti">${tray}</span><span class="clk">23:59 <em>Fri 01.01.27</em></span></div>`;

// B: dots. Workspaces in Doto, apps as a count only when not current. Clock in dots.
const barB = () => `<div class="bar dots">${ws.map(([n, a]) => `<span class="w${n === CUR ? " on" : ""}${a.length ? " has" : ""}">${n}</span>`).join("")}
  <span class="sp"></span><span class="ti">${tray}</span><span class="clk d">23:59</span></div>`;

// C: ruler. 24 px tall, ticks. Current tick is full height and lit.
const barC = () => `<div class="bar ruler">${ws.map(([n, a]) => `<span class="w${n === CUR ? " on" : ""}${a.length ? " has" : ""}"><i></i><b>${n}</b></span>`).join("")}
  <span class="sp"></span><span class="clk">23:59</span></div>`;

// D: pills. No bar. A pill in the middle holds the workspaces, a pill at the right holds the clock and tray.
const barD = () => `<div class="bar none"><span class="pill mid">${ws.map(([n, a]) => `<span class="w${n === CUR ? " on" : ""}${a.length ? " has" : ""}">${n}</span>`).join("")}</span>
  <span class="pill right"><span class="ti">${tray}</span>23:59</span></div>`;

const stage = (bg, inner) => `<div class="st ${bg}">${inner}</div>`;
const col = (t, pick, note, body) => `<div class="variant"><div class="vt"><span>${t}</span>${pick ? `<span class="pick">Recommended</span>` : ""}</div>${body}<div class="note">${note}</div></div>`;
const board = (n, title, lede, cols, grid) => `<div class="board"><div class="bhead"><span>DATUM / v5 proposal</span><span>${n}</span></div><h1>${title}</h1><div class="lede">${lede}</div>
  <div class="variants" style="grid-template-columns:${grid}">${cols}</div></div>`;

const STRIPS5 = () => ["A", "B", "C", "D"].map((k) => { const f = { A: barA, B: barB, C: barC, D: barD }[k];
  return stage("black", f()) + stage("wall", f()) + stage("wall b", f()); }).join("");

const BOARDS5 = {
  bars: () => board("17", "Bar", "Today: 9 px numbers, colored app icons, colored tray icons, a 40 px strip. Three voices, none leads. The same nine workspaces and apps in four shapes, on black and on a wallpaper.",
    col("A / Strip", true, "Numbers in Geist Mono, the current one lit from below. Each app is one ink mark, so the count reads before the icon does. Tray icons in ink; a colored icon means it needs you. Keeps the 40 px strip, so panels hang from a real edge.",
      stage("black", barA()) + stage("wall", barA())) +
    col("B / Dots", false, "Workspaces in the dot face, like the clock. Quieter, but the bar and the desktop display then share one voice, and a second row of dots on the screen is noise.",
      stage("black", barB()) + stage("wall", barB())) +
    col("C / Ruler", false, "24 px. Ticks like a ruler; the current tick is full height. The most device-like and the least in the way. Hover widens it to 40 px with icons.",
      stage("black", barC()) + stage("wall", barC())) +
    col("D / Pills", false, "No bar at all. Two pills: workspaces in the middle, clock and tray at the right. Best over a wallpaper. Panels hang from the pills.",
      stage("black", barD()) + stage("wall", barD())), "1fr 1fr"),
};
