// v4 proposal: launcher and session menu. Two options each.
const I = "file:///usr/share/icons/hicolor/";
const APP = {
  Zen: I + "128x128/apps/zen-browser.png", Ghostty: I + "128x128/apps/com.mitchellh.ghostty.png",
  Dolphin: I + "scalable/apps/org.kde.dolphin.svg", Steam: I + "256x256/apps/steam.png",
  Spotify: I + "128x128/apps/spotify.png", Firefox: I + "scalable/apps/firefox.svg", btop: I + "scalable/apps/btop.svg",
};
const KIND = { Zen: "Browser", Ghostty: "Terminal", Dolphin: "Files", Steam: "Games", Spotify: "Music", Firefox: "Browser", btop: "Monitor" };
const cap = (k) => `<span class="cap">${k}</span>`;
const hint = (k, t) => `<span class="hint">${[].concat(k).map(cap).join("")}${t}</span>`;
const tabs = (on) => `<div class="row" style="gap:2px;padding:8px 10px">${[["", "Apps"], ["/", "Files"], [":", "Settings"], ["#", "Clipboard"], ["=", "Calc"], ["&gt;", "Command"]]
  .map(([k, t]) => `<span class="tab${t === on ? " on" : ""}">${k ? cap(k) : ""}${t}</span>`).join("")}</div>`;
const prompt = (q, ph) => `<div class="row name" style="height:56px;padding:0 22px;font-size:22px">${q}<i class="cur"></i>${q ? "" : `<span class="muted" style="margin-left:8px">${ph}</span>`}</div>`;
const mark = (n, q) => { const i = n.toLowerCase().indexOf(q); return q && i >= 0 ? n.slice(0, i) + `<u>${n.slice(i, i + q.length)}</u>` + n.slice(i + q.length) : n; };
const lr = (n, sel, q = "") => `<div class="lr name${sel ? " sel" : ""}"><img src="${APP[n]}"><span>${mark(n, q)}</span><span class="k muted">${KIND[n]}</span>${sel ? cap("↵") : ""}</div>`;
const foot = (h) => `<div class="rule f"></div><div class="row" style="gap:18px;height:38px;padding:0 22px">${h.join("")}</div>`;

const launcherA = (q) => `<div class="card" style="width:600px">${prompt(q, "Search apps")}<div class="rule t"></div>${tabs("Apps")}<div class="rule f"></div>
  <div style="padding:4px 10px 10px">${q
    ? lr("Steam", true, q) + lr("Spotify", false, q)
    : `<div class="sec">Used most</div>` + ["Zen", "Ghostty", "Dolphin", "Steam"].map((n, i) => lr(n, !i)).join("") + `<div class="sec">All apps</div>` + ["btop", "Firefox"].map((n) => lr(n)).join("")}</div>
  ${foot([hint("↵", "Open"), hint(["▲", "▼"], "Select"), hint("Esc", "Close")])}</div>`;

const launcherB = () => `<div class="card" style="width:800px">${prompt("", "Search apps")}<div class="rule t"></div>${tabs("Apps")}<div class="rule f"></div>
  <div style="display:flex"><div style="width:400px;padding:10px;border-right:1px solid var(--faint)">${["Zen", "Ghostty", "Dolphin", "Steam", "Spotify", "btop"].map((n, i) => lr(n, i === 1)).join("")}</div>
  <div style="flex:1;padding:22px"><img src="${APP.Ghostty}" style="width:72px;height:72px"><div class="name" style="font-size:20px;font-weight:500;margin-top:14px">Ghostty</div>
  <div class="name muted" style="font-size:13px;margin-top:4px">Terminal</div>
  <div class="row" style="gap:8px;margin-top:22px"><span class="cell i" style="height:28px;padding:0 12px">Open</span><span class="cell b" style="height:28px;padding:0 12px">New window</span></div></div></div>
  ${foot([hint("↵", "Open"), hint("Tab", "Actions"), hint("Esc", "Close")])}</div>`;

const G = {
  lock: `<rect x="9" y="18" width="22" height="16"/><path d="M13 18v-5a7 7 0 0 1 14 0v5M20 24v5"/>`,
  sleep: `<path d="M27 25A12 12 0 1 1 17 9a10 10 0 0 0 10 16z"/>`,
  out: `<path d="M22 7H8v26h14M16 20h18M28 14l6 6-6 6"/>`,
  re: `<path d="M32 20a12 12 0 1 1-4-9M29 5v7h-7"/>`,
  off: `<path d="M20 6v14M12 11a12 12 0 1 0 16 0"/>`,
};
const svg = (g) => `<svg viewBox="0 0 40 40">${G[g]}</svg>`;
const S = [["lock", "Lock", "L"], ["sleep", "Suspend", "S"], ["out", "Log out", "O"], ["re", "Reboot", "R"], ["off", "Shut down", "P"]];
const sb = ([g, n, k], st) => `<div class="sb ${st}"><div class="between" style="align-items:flex-start">${svg(g)}${cap(k)}</div><div><div class="n">${st === "arm" ? "Press again" : n}</div>${st === "arm" ? `<div class="count"></div>` : ""}</div></div>`;
const facts = `<div class="between" style="height:44px;padding:0 18px"><span>Session</span><span class="muted">Up 5 h 12 min</span></div>`;
const sessionA = (sel, arm) => `<div class="card" style="width:760px">${facts}<div class="rule t"></div>
  <div style="display:flex;gap:24px;padding:14px 18px 18px"><div style="flex:2"><div class="muted" style="font-size:10px;margin-bottom:8px">Apps stay open</div><div style="display:flex;gap:8px">${S.slice(0, 2).map((s, i) => sb(s, i === sel ? "sel" : "")).join("")}</div></div>
  <div style="flex:3"><div class="muted" style="font-size:10px;margin-bottom:8px">Closes 4 windows</div><div style="display:flex;gap:8px">${S.slice(2).map((s, i) => sb(s, i + 2 === arm ? "arm" : "")).join("")}</div></div></div>
  ${foot([hint(["◀", "▶"], "Select"), hint("↵", "Confirm"), hint("Esc", "Close")])}</div>`;
const sr = ([g, n, k], st) => `<div class="sr ${st}">${svg(g)}${st === "arm" ? n + ": press again" : n}<span class="k">${cap(k)}</span></div>`;
const sessionB = (sel, arm) => `<div class="card" style="width:360px">${facts}<div class="rule t"></div><div style="padding:8px">
  <div class="sec">Apps stay open</div>${S.slice(0, 2).map((s, i) => sr(s, i === sel ? "sel" : "")).join("")}<div class="sec">Closes 4 windows</div>${S.slice(2).map((s, i) => sr(s, i + 2 === arm ? "arm" : "")).join("")}</div>
  ${foot([hint("↵", "Confirm"), hint("Esc", "Close")])}</div>`;

const col = (t, pick, mode, body, note) => `<div class="variant"><div class="vt"><span>${t}</span>${pick ? `<span class="pick">Recommended</span>` : ""}</div>
  <div class="surface ${mode}"><div class="stage" style="gap:20px;flex-direction:column;align-items:center">${body}</div></div><div class="note">${note}</div></div>`;
const board = (n, title, lede, cols, grid) => `<div class="board"><div class="bhead"><span>DATUM / v4 proposal</span><span>${n}</span></div><h1>${title}</h1><div class="lede">${lede}</div>
  <div class="variants" style="grid-template-columns:${grid}">${cols}</div></div>`;
const BOARDS4 = {
  launcher: () => board("15", "Launcher", "Today: 80 apps in capital letters, no icons, and the modes look like key hints at the bottom.",
    col("A / One list", true, "dark", launcherA("") + launcherA("s"), "App icons and normal case. Modes are tabs you can click. The most used apps come first. Typed letters are underlined.") +
    col("B / List and details", false, "light", launcherB(), "Adds a side pane with a large icon and the app's own actions, for example New window. Wider, and slower to read."), "1fr 1fr"),
  session: () => board("16", "Session", "Today: a plain list where Lock and Shut down look almost the same.",
    col("A / Buttons in a row", true, "dark", sessionA(0) + sessionA(-1, 4), "Large buttons in two groups: apps stay open, or apps close, with the real window count. One letter picks. The second press is red, with a bar for the 3 seconds left.") +
    col("B / Grouped list", false, "light", `<div style="display:flex;gap:20px">${sessionB(0)}${sessionB(-1, 4)}</div>`, "Same groups, letters and red step, in the small list shape of today."), "1fr 1fr"),
};
