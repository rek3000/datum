.pragma library
// DATUM's own pictures, made of dots. They all show one small place: a survey
// station on a hill, the sky above it, and cairns (stacks of stones, the
// oldest datum mark). A picture is a list of text rows for Dots.qml:
//   #  ink     o  ink, muted     -  dim     .  empty

function random(seed) {
  let h = 2166136261;
  for (const c of String(seed)) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  return () => {
    h = h + 0x6D2B79F5 | 0;
    let t = Math.imul(h ^ h >>> 15, 1 | h);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
const blank = (w, h) => Array.from({ length: h }, () => new Array(w).fill("."));
const rows = (g) => g.map((r) => r.join(""));
function put(g, x, y, c) { if (y >= 0 && y < g.length && x >= 0 && x < g[0].length) g[y][x] = c; }
// Stamp a picture with its bottom left at x, y. "_" clears a dot.
function stamp(g, pic, x, y, swap) {
  pic.forEach((r, j) => [...r].forEach((c, i) => { if (c !== ".") put(g, x + i, y - pic.length + 1 + j, c === "_" ? "." : swap?.[c] ?? c); }));
}
// The same, with a clear line around it, so it stands out from the sun behind.
function cut(g, pic, x, y, swap) {
  for (const [i, j] of [[-1, 0], [1, 0], [0, -1], [-1, -1], [1, -1]]) stamp(g, pic.map((r) => r.replace(/[^.]/g, "_")), x + i, y + j);
  stamp(g, pic, x, y, swap);
}
function disc(g, x, y, r, at) {
  for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) if (i * i + j * j <= r * r + r * 0.6) put(g, x + i, y + j, at(i, j));
}
// phase 0..1: 0 new, 0.25 first quarter, 0.5 full. The dark part stays dim.
function moon(g, x, y, r, phase) {
  disc(g, x, y, r, (i, j) => {
    const edge = Math.cos(2 * Math.PI * phase) * Math.sqrt(Math.max(0, r * r + r * 0.6 - j * j));
    return (phase < 0.5 ? i > edge : i < -edge) ? "#" : "-";
  });
}
function phase(date) { const d = (date.getTime() - 947182440000) / 86400000 / 29.530588; return d - Math.floor(d); }

// w: the window, d: the door, b: the walls.
const station = [
  "................#.",
  "..............#####",
  ".....bbbbb......#.",
  "...bbbbbbb_b....#.",
  "..bbbbbbb_bbb...#.",
  ".bbbbbbb_bbbbb..#.",
  ".bbbbbb_bbbbbb..#.",
  "................#.",
  "bbbbbbbbbbbbbbbbbb",
  "bbwwbbwwbbbbdddbbb",
  "bbwwbbwwbbbbdddbbb",
  "bbbbbbbbbbbbdddbbb",
  "bbbbbbbbbbbbdddbbb",
  "bbbbbbbbbbbbdddbbb",
];
const walker = [".#.", ".#.", "###", ".#.", "#.#", "#.#"];

// DATUM's mark: a four-point waypoint sparkle. One simple shape, the mark a
// survey map and a game map both use. Even on both axes, so it centres.
const mark = [
  ".....##.....",
  ".....##.....",
  "....####....",
  "...#.##.#...",
  "..#..##..#..",
  "####.##.####",
  "####.##.####",
  "..#..##..#..",
  "...#.##.#...",
  "....####....",
  ".....##.....",
  ".....##.....",
];

// A stack of stones that belongs to one name: the same name gives the same stack.
function cairn(name, size) {
  const g = blank(size, size), rnd = random(name);
  let y = size - 1, w = size - 2 - Math.floor(rnd() * 3), x = Math.floor((size - w) / 2), tone = rnd() < 0.5;
  while (y > 1 && w >= 2) {
    const h = Math.min(y + 1, w < 4 ? 2 : 2 + Math.floor(rnd() * 2.6));
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      const corner = (i === 0 || i === w - 1) && (j === 0 || (h > 2 && j === h - 1)) && w > 2;
      if (!corner) put(g, x + i, y - j, tone ? "#" : "o");
    }
    y -= h; tone = !tone;
    const next = Math.min(w + 1, Math.round(w * (0.55 + rnd() * 0.5)) - (w < 5 ? 1 : 0));
    x = Math.max(0, Math.min(size - next, x + Math.round((w - next) / 2 + (rnd() - 0.5) * 3))); w = next;
  }
  return rows(g);
}

// The land for one day. day: text that picks the hills. sky: 0..1, the way of
// the sun or the moon from left to right. song: a name for a cairn, or "".
function land(w, h, day, sky, night, moonPhase, song) {
  const g = blank(w, h), rnd = random(day);
  const star = random(day + " stars");    // apart from rnd, so the hills are the same by night
  if (night) for (let n = Math.round(w * h / 90); n > 0; n--) put(g, Math.floor(star() * w), Math.floor(star() * h * 0.7), star() < 0.3 ? "o" : "-");
  const r = 4, sx = Math.round(r + sky * (w - 2 * r)), sy = Math.round(h - 4 - Math.pow(Math.sin(Math.PI * sky), 0.6) * (h - 8));
  if (night) moon(g, sx, sy, r, moonPhase); else disc(g, sx, sy, r, () => "#");
  const wave = (parts) => { const p = parts.map(([len, amp]) => [2 * Math.PI / (len * (0.8 + 0.4 * rnd())), amp, rnd() * 7]); return (x) => p.reduce((s, [f, a, o]) => s + a * Math.sin(x * f + o), 0); };
  const far = wave([[90, 0.15], [37, 0.09], [13, 0.03]]), near = wave([[120, 0.1], [50, 0.05]]);
  const pad = Math.round(w * (0.6 + 0.25 * rnd())), padY = Math.round(h * 0.28 + h * near(pad));
  for (let x = 0; x < w; x++) {
    const f = Math.round(h * (0.34 + far(x)));
    for (let y = 0; y < f; y++) put(g, x, h - 1 - y, (f - y - 1) % 3 === 0 ? "-" : ".");
    const d = Math.max(0, Math.abs(x - pad) - 17) / 14, n = Math.max(2, Math.round(d < 1 ? padY + (h * (0.28 + near(x)) - padY) * d : h * (0.28 + near(x))));
    for (let y = 0; y < n; y++) put(g, x, h - 1 - y, y === n - 1 ? "o" : ".");
    for (let y = n - 4; y >= 0; y -= 3) put(g, x, h - 1 - y, "-");
  }
  cut(g, station, pad - 13, h - 1 - padY, night ? { b: "o", w: "#", d: "o" } : { b: "#", w: "_", d: "o" });
  if (song) cut(g, cairn(song, 9), pad + 7, h - 1 - padY);
  return rows(g);
}

// The mark, 12 x 12, for the bar, the launcher and About.
function icon() { return mark.slice(); }

// Small scenes, 26 x 18: the mark in a state, centred on its ground line.
function scene(name) {
  const g = blank(26, 18), y = 16, day = { b: "#", w: "_", d: "o" };
  const at = Math.round((26 - mark[0].length) / 2);
  for (let x = 0; x < 26; x++) put(g, x, 17, "o");
  if (name === "lock") stamp(g, mark, at, y);
  else if (name === "suspend") { moon(g, 22, 3, 3, 0.15); stamp(g, mark, at, y, { "#": "o" }); }
  else if (name === "logout") { stamp(g, mark, at, y); stamp(g, walker, 22, y); }
  else if (name === "reboot") { disc(g, 22, 8, 3, () => "o"); stamp(g, mark, at, y, day); }
  else if (name === "poweroff") stamp(g, mark, at, y, { "#": "o" });
  else if (name === "quiet") { stamp(g, mark, at, y, { "#": "o" }); stamp(g, cairn("datum", 7), 19, y); }
  else if (name === "about") { stamp(g, mark, at, y); stamp(g, cairn("datum", 7), 19, y); }
  else if (name === "empty") { for (let x = 1; x < 15; x += 3) put(g, x, 16, "-"); stamp(g, walker, 16, y); }
  return rows(g);
}

// A speaker, 16 x 15, with one arc for each third of the level.
function speaker(level, muted) {
  const g = blank(16, 15);
  for (let y = 5; y < 10; y++) for (let x = 0; x < 3; x++) put(g, x, y, "#");
  for (let x = 3; x < 7; x++) for (let y = 7 - x; y <= 7 + x; y++) put(g, x, y, "#");
  if (muted) for (let i = 0; i < 5; i++) { put(g, 10 + i, 5 + i, "o"); put(g, 14 - i, 5 + i, "o"); }
  else for (let n = 0; n < (level <= 0 ? 0 : level < 34 ? 1 : level < 67 ? 2 : 3); n++)
    for (let y = -2 - 2 * n; y <= 2 + 2 * n; y++) put(g, 10 + 2 * n - (Math.abs(y) > n ? 1 : 0), 7 + y, "*");
  return rows(g);
}
