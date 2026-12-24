// DATUM v3 boards. Each page is a board or a full screen built from lib/v3.js.

function boardV3({ code, title, lede, cols, variants }) {
  return board({ code, title, lede, cols, variants }).replace("REV 0.2", "REV 0.3 · V3 PROPOSAL");
}
const LD3 = (fn, opts = {}) => `<div class="pair" style="grid-template-columns:1fr 1fr">${swatch(fn(), "light", opts)}${swatch(fn(), "dark", opts)}</div>`;

// still frames of one animated state: negative delays pick the frame
function frames(kind, n = 6, period = 1.2) {
  return `<div class="strip">${Array.from({ length: n }, (_, i) => `<div class="paused" style="--d:-${(period * i / n).toFixed(2)}s">${stateCell(kind, { size: 48 })}</div>`).join("")}</div>`;
}

const BOARDS3 = {
  tile: () => boardV3({
    code: "09", title: "Tile",
    lede: "Every reference is built from framed cells: stamps, specimen cards, pedal screens, a boarding pass. Today our widgets float on the wallpaper with nothing around them. The tile is the missing primitive. It has a 1 px ink frame and 4 px corners. It can add an index in the top border, crop marks, and a tear-off stub with rotated values. Every label is real data.",
    cols: "1fr 1fr",
    variants: [
      { name: "A / CARD WITH INDEX AND CROP MARKS", verdict: "PICK", html: LD3(() => T.clock(400).replace("font-size:150px", "font-size:104px"), { pad: 24 }),
        note: "From the specimen cards. The index is the tile's order on the surface (001, 002), not a fake serial. Crop marks only on the one hero tile per surface." },
      { name: "B / TICKET WITH STUB", verdict: "PICK", html: LD3(() => T.media(400).replace("font-size:30px", "font-size:24px").replace(/n: 64/, "n: 40"), { pad: 24 }),
        note: "From the boarding pass and the flight panel. The stub repeats the key values rotated, so they read at a glance from the side. Used for media, the lock screen and Settings page headers." },
      { name: "C / INVERSE HEADER (LCD)", verdict: "PICK FOR OSD AND PANELS", html: LD3(() => `<div class="row" style="gap:12px;align-items:stretch">
          ${[["VOL", V.vol, "SPEAKERS"], ["BRI", 64, "HDMI-A-1"], ["BAT", V.bat, "NOT CHARGING"]].map(([k, v, s]) => `<div class="lcd" style="width:130px"><div class="bar">${k}</div><div class="dots" style="font-size:44px;text-align:center;line-height:1">${v}</div>${ticks({ w: 108, value: v, h: 12 })}<div style="font-size:9px;text-align:center" class="muted">${s}</div></div>`).join("")}</div>`, { pad: 24 }),
        note: "From the pedal screens. A filled ink header names the cell, Doto shows the value. Fits the OSD and quick panels, where many small cells sit side by side." },
      { name: "D / STAMP", verdict: "PICK FOR WORKSPACE NUMERAL", html: LD3(() => `<div class="row" style="gap:12px">
          <div class="tile" style="width:200px;height:200px;background:var(--ink);color:var(--paper)"><div style="position:absolute;left:14px;top:12px;font-size:10px">WORKSPACE</div><div class="num" style="position:absolute;left:10px;bottom:0;font-size:120px;line-height:.9;letter-spacing:-.05em">03</div><div style="position:absolute;right:10px;top:12px;bottom:12px;writing-mode:vertical-rl;font-size:9px;opacity:.62">ZEN · GHOSTTY</div></div>
          <div class="tile" style="width:200px;height:200px"><div style="position:absolute;left:14px;top:12px;font-size:10px">CPU %</div><div class="dots" style="position:absolute;left:12px;bottom:10px;font-size:96px;line-height:.9">${V.cpu}</div><div style="position:absolute;right:10px;top:12px;bottom:12px;writing-mode:vertical-rl;font-size:9px;opacity:.62">${V.kernel.toUpperCase()}</div></div></div>`, { pad: 24 }),
        note: "From the stamp sheet: one big glyph, a small caption, a rotated side line. We take the composition and leave the stamp colours. Only the active workspace tile is inverse." },
    ],
  }),

  desktop: () => boardV3({
    code: "10", title: "Desktop",
    lede: "Today the desktop is one column of widgets and an outline numeral, and 70 % of the screen is empty. Three layouts on the tile. All three keep the ruled bar, now with 1-bit icons. Full-size screens are in v3/desktop-*.html.",
    cols: "1fr 1fr",
    variants: [
      { name: "A / TILE GRID", verdict: "PICK", html: scaled(deskA(), .45, "light"),
        note: "Four tiles in two columns plus a solid numeral tile. Calm and ordered, like the specimen sheet. Easiest to build: each tile is one Quickshell component." },
      { name: "A / TILE GRID · DARK", verdict: "", html: scaled(deskA(), .45, "dark"), note: "Same layout. Tiles take the paper colour, so the frame does the work." },
      { name: "B / INSTRUMENT PANEL", verdict: "ALT", html: scaled(deskB(), .45, "light"),
        note: "Like the flight display. Many readouts on one grid, no frames except the media ticket. Strong, but busy for a screen you see all day." },
      { name: "C / STAMP SHEET", verdict: "ALT", html: scaled(deskC(), .45, "dark"),
        note: "One glyph per tile, captions on the edge. The most striking. The numbers need more room than a 300 px tile gives them." },
    ],
  }),

  icons: () => boardV3({
    code: "11", title: "Icons",
    lede: "The live tray shows the apps' own colour icons, which breaks ink-only. Two monochrome sets for our own status icons. App tray icons will be tinted to ink with a mask, and an app that needs you gets the red dot.",
    cols: "1fr 1fr",
    variants: [
      { name: "A / 1-BIT PIXEL, 12 × 12", verdict: "PICK", html: LD3(() => `<div style="display:grid;grid-template-columns:repeat(8,1fr);gap:18px 10px">${Object.keys(PIX).map((k) => `<div style="display:grid;justify-items:center;gap:8px">${pix(k, { px: 2 })}<span style="font-size:9px" class="muted">${k.toUpperCase()}</span></div>`).join("")}</div>`, { pad: 24 }),
        note: "Drawn on the LCD grid of the pedal screens. Sharp at 1× and 2× because every pixel is placed. Matches Doto. Shown here at 2×." },
      { name: "B / STROKE 1.5, 16 × 16", verdict: "ALT", html: LD3(() => `<div style="display:grid;grid-template-columns:repeat(8,1fr);gap:18px 10px">${Object.keys(STROKE).map((k) => `<div style="display:grid;justify-items:center;gap:8px">${sicon(k, 24)}<span style="font-size:9px" class="muted">${k.toUpperCase()}</span></div>`).join("")}</div>`, { pad: 24 }),
        note: "Square caps, one weight, like the icon row of the state sheet. Smoother, less character. Better for the launcher at larger sizes." },
      { name: "C / BAR WITH PIXEL ICONS", verdict: "PICK", html: `<div class="pair">${swatch(barV3().replace("width:1920px", "width:880px").replace(/<div class="row" style="gap:10px;align-items:baseline">[\s\S]*?<\/div>/, "<div></div>"), "light", { pad: 0 })}${swatch(barV3().replace("width:1920px", "width:880px").replace(/<div class="row" style="gap:10px;align-items:baseline">[\s\S]*?<\/div>/, "<div></div>"), "dark", { pad: 0 })}</div>`,
        note: "Icon next to its value: WLAN0, 23, 98. The red square on the bell is the one red mark: unread notifications." },
      { name: "D / APP ICONS TINTED", verdict: "PICK", html: LD3(() => `<div class="row" style="gap:28px">
          <div><div class="muted" style="font-size:9px;margin-bottom:8px">TODAY</div><span class="row" style="gap:10px">${["#5865F2", "#F0A020", "#3D3D3D", "#2E8B57"].map((c) => `<i style="width:14px;height:14px;border-radius:3px;background:${c};display:block"></i>`).join("")}</span></div>
          <div><div class="muted" style="font-size:9px;margin-bottom:8px">V3 · MASKED TO INK</div><span class="row" style="gap:10px">${["#000", "#000", "#000", "#000"].map((_, i) => `<span style="position:relative"><i style="width:14px;height:14px;border-radius:3px;background:var(--ink);display:block;${i === 1 ? "" : ""}"></i>${i === 1 ? '<i style="position:absolute;right:-3px;top:-3px;width:5px;height:5px;background:var(--signal);display:block"></i>' : ""}</span>`).join("")}</span></div></div>`, { pad: 24 }),
        note: "Quickshell draws tray icons through a ColorOverlay in ink. The shape stays, so the user still recognises the app. Shapes here are stand-ins for the real tray icons." },
    ],
  }),

  states: () => boardV3({
    code: "12", title: "States",
    lede: "The state sheet names every animation the system shows. We have springs for windows, but no named states. Eight states, each one cell, each drawn with the same tokens. Motion uses steps, not easing: it ticks like a terminal. The live page (v3/12-states.html) animates. The PNG shows six still frames per state.",
    cols: "1fr 1fr",
    variants: [
      ["busy", "BUSY", "Arc steps around a faint ring, 12 steps a second. Launching an app, applying display changes.", 1],
      ["waiting", "WAITING", "Three squares light one after another. Waiting for the network or a password check.", 1.2],
      ["connecting", "CONNECTING", "Wi-Fi arcs build from the dot up. Network and Bluetooth joins.", 1.6],
      ["syncing", "SYNCING", "A red marker sweeps the tick scale. Copy, download, update progress with no known total.", 1.4],
      ["done", "DONE", "A pixel check, held 1 s, then the cell returns to idle. No motion.", 1],
      ["error", "ERROR", "A red cross blinks twice and stays. The status line says what failed.", 1],
      ["idle", "IDLE", "One square. The resting state of every cell.", 1],
      ["recording", "RECORDING", "Red square blinks once a second, with REC. Mic or screen capture on.", 1.2],
    ].map(([k, n, note, p]) => ({ name: n, verdict: "", html: LD3(() => `<div class="row" style="gap:24px">${stateCell(k)}${frames(k, 6, p)}</div>`, { pad: 16 }), note })),
  }),

  faces: () => boardV3({
    code: "13", title: "Display face",
    lede: "Geist is clean and neutral, which is why the desktop has no voice. The references each get their identity from one face. Candidates for the big numerals only (clock, workspace, lock screen). Labels stay Geist Mono, read-outs stay Doto. All OFL.",
    cols: "1fr 1fr 1fr",
    variants: FACES.map(([n, fam, wt, note], i) => ({
      name: n, verdict: i === 3 ? "PICK TO TEST" : i === 1 ? "ALT" : i === 0 ? "CURRENT" : "",
      html: LD3(() => `<div style="font-family:'${fam}';font-weight:${wt};font-size:${fam.includes('Mono') || fam === 'Doto' ? 66 : 92}px;line-height:.9;letter-spacing:-.03em;text-transform:none;white-space:nowrap">${V.time}</div>
        <div style="font-family:'${fam}';font-weight:${wt};font-size:${fam.includes('Mono') ? 24 : 30}px;line-height:1;margin-top:14px;text-transform:none;white-space:nowrap">03 · ${V.temp}° · ${V.bat}%</div>`, { pad: 20 }),
      note,
    })),
  }),

  settings: () => boardV3({
    code: "14", title: "Settings on the tile",
    lede: "Settings today is usable but generic. v3 keeps every control and the keyboard path. It adds three tile moves: the page header becomes a ticket whose stub shows the page's live values, each section becomes a framed group with an index in its border, and the page list gets group numbers. Full size: v3/settings-power-*.html.",
    cols: "1fr 1fr",
    variants: [
      { name: "TODAY (V2)", verdict: "", html: `<img src="../png/settings/ux-power-dark.png" style="width:100%;display:block;outline:1px solid rgba(20,20,20,.25)">`,
        note: "Hairline sections, big sans title. Correct, but nothing says DATUM." },
      { name: "V3", verdict: "PICK", html: scaled(settingsV3("dark").replace(/^<div class="dark">/, "<div>"), .4375, "dark"),
        note: "Same rows and controls. The stub answers the first question of the page (how is the battery, what locks when) before you read a row." },
    ],
  }),
};

const SCREENS3 = {
  "desktop-a-light": () => `<div class="light">${deskA()}</div>`,
  "desktop-a-dark": () => `<div class="dark">${deskA()}</div>`,
  "desktop-b-light": () => `<div class="light">${deskB()}</div>`,
  "desktop-c-dark": () => `<div class="dark">${deskC()}</div>`,
  "settings-power-dark": () => settingsV3("dark"),
  "settings-power-light": () => settingsV3("light"),
};
