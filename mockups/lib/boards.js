// Component boards: each tests 2 to 4 variants in light and dark, with a verdict.
// Research notes behind each verdict live in docs/component-research.md.

const LD = (fn, opts = {}) => `<div class="pair">${swatch(fn(), "light", opts)}${swatch(fn(), "dark", opts)}</div>`;
// side-by-side light | dark, for boards with two rows of variants
const LDrow = (fn, opts = {}) => `<div class="pair" style="grid-template-columns:1fr 1fr">${swatch(fn(), "light", opts)}${swatch(fn(), "dark", opts)}</div>`;

const BOARDS = {
  bar: () => board({
    code: "01", title: "Bar",
    lede: "macOS keeps one full-width menu bar and Pond moves everything into a side rail. We tested four layouts at real size. The bar holds the workspaces, the active window, the tray, status and the clock.",
    cols: "1fr",
    variants: [
      { name: "A / RULED FULL WIDTH", verdict: "PICK", html: LD(() => bar({ variant: "ruled", width: 1824 }), { pad: 0 }),
        note: "Reads like a spec-sheet header. Stays in one place, so muscle memory works like the macOS menu bar. Costs 32 px." },
      { name: "B / ISLANDS", verdict: "ALT", html: LD(() => bar({ variant: "islands", width: 1824 }), { pad: 0 }),
        note: "Three floating groups. Lighter on screen, but 44 px tall and the gaps break the grid. Keep as an option for large monitors." },
      { name: "C / QUIET", verdict: "PICK FOR FULLSCREEN", html: LD(() => bar({ variant: "quiet", width: 1824 }), { pad: 0 }),
        note: "Workspaces, battery and time only, no background. Used when a window is fullscreen or in focus mode. The bar swaps to this, it does not hide." },
      { name: "D / SIDE RAIL", verdict: "REJECT", html: `<div class="row" style="gap:8px">${swatch(rail({ h: 210 }), "light", { pad: 0 })}${swatch(rail({ h: 210 }), "dark", { pad: 0 })}<div class="note" style="margin:0 0 0 16px;max-width:900px">Pond's choice. It suits niri, where windows scroll sideways. In Hyprland the window title has no room, and vertical time reads badly. Rejected.</div></div>`,
        note: "" },
    ],
  }),

  workspaces: () => board({
    code: "02", title: "Workspaces and tray",
    lede: "Workspace state comes from Quickshell.Hyprland. Tray items come from Quickshell.Services.SystemTray, and their menus open through QsMenuOpener, so we can draw app menus in our own style.",
    cols: "1fr 1fr 1fr",
    variants: [
      { name: "A / NUMBERED CELLS", verdict: "PICK", html: LD(() => workspaces("cells")),
        note: "Only occupied workspaces plus the active one. The active cell is the single red element in the bar." },
      { name: "B / RULER", verdict: "ALT", html: LD(() => workspaces("ruler")),
        note: "All nine slots as ticks: tall means occupied. Shows empty slots, but ticks are small click targets." },
      { name: "C / WINDOW COUNT DOTS", verdict: "REJECT", html: LD(() => workspaces("matrix")),
        note: "Dots show real window counts, but nobody needs that count in the bar. Micrographic noise. Rejected." },
      { name: "D / TRAY", verdict: "PICK", html: LD(() => tray()),
        note: "Icons forced to one ink color. A red dot marks an item that needs attention (Steam here)." },
      { name: "E / TRAY MENU", verdict: "PICK", html: LD(trayMenu, { pad: 10 }),
        note: "KeePassXC's own menu drawn as a DATUM menu list. Same snap selection as the launcher." },
      { name: "F / OVERFLOW", verdict: "PICK", html: LD(() => `<span class="row" style="gap:2px">${tray(["tray_kp", "tray_steam", "tray_vpn"], -1)}<span class="cell b" style="height:20px">+2</span></span>`),
        note: "More than four items collapse into a counter cell. The tray never pushes the clock." },
    ],
  }),

  launcher: () => board({
    code: "03", title: "Launcher",
    lede: "Spotlight is one field and a short list. The phosphor menu reference adds a cursor and a key legend. The System 7 Finder list view groups results under disclosure triangles. Apps come from Quickshell DesktopEntries.",
    cols: "1fr 1fr 1fr",
    variants: [
      { name: "A / MENU", verdict: "PICK", html: LD(() => launcher("menu", { w: 520 }), { pad: 20 }),
        note: "Default mode. The key legend teaches the prefixes. Selection snaps with no animation, like a terminal." },
      { name: "B / SPOTLIGHT", verdict: "ALT", html: LD(() => launcher("spotlight", { w: 520 }), { pad: 20 }),
        note: "The simplest and most macOS. It loses the legend, so modes are harder to discover. Kept as a compact setting." },
      { name: "C / FINDER LIST", verdict: "PICK FOR / FILES", html: LD(() => launcher("finder", { w: 520 }), { pad: 20 }),
        note: "Too dense for apps, ideal for files and mixed results. Used when the query starts with /." },
    ],
  }),

  decoration: () => board({
    code: "04", title: "Window decoration",
    lede: "Hyprland draws borders only. The hyprbars plugin adds title bars, but only in solid colors with a text title. Patterned bars such as the classic Mac pinstripes need a Quickshell overlay that follows window geometry over IPC.",
    cols: "1fr 1fr 1fr 1fr",
    variants: [
      { name: "A / BORDER", verdict: "PICK V1", html: `<div class="pair">${swatch(windowFrame("border", { w: 380, h: 170 }), "light", { pad: 14 })}${swatch(windowFrame("border", { w: 380, h: 170, active: false }), "dark", { pad: 14 })}</div>`,
        note: "Native Hyprland: 1 px ink when active, faint when not (bottom). Zero cost. Ships first." },
      { name: "B / LABEL TAB", verdict: "PICK V3", html: `<div class="pair">${swatch(windowFrame("tab", { w: 380, h: 150 }), "light", { pad: 14 })}${swatch(windowFrame("tab", { w: 380, h: 150 }), "dark", { pad: 14 })}</div>`,
        note: "A small workspace and class tag on the focused window only. Needs the overlay. Prototype and measure lag while dragging." },
      { name: "C / PINSTRIPE", verdict: "ALT", html: `<div class="pair">${swatch(windowFrame("stripes", { w: 380, h: 170 }), "light", { pad: 14 })}${swatch(windowFrame("stripes", { w: 380, h: 170 }), "dark", { pad: 14 })}</div>`,
        note: "System 7 title bar. Charming, but a full title bar on every tiled window wastes space. Maybe for floating windows only." },
      { name: "D / HYPRBARS SOLID", verdict: "REJECT", html: `<div class="pair">${swatch(windowFrame("solid", { w: 380, h: 170 }), "light", { pad: 14 })}${swatch(windowFrame("solid", { w: 380, h: 170 }), "dark", { pad: 14 })}</div>`,
        note: "Possible today, but heavy black bars on every window, and the plugin must be rebuilt for each Hyprland release. Rejected." },
    ],
  }),

  notify: () => board({
    code: "05", title: "Notifications and OSD",
    lede: "Quickshell.Services.Notifications provides the server, so the shell owns org.freedesktop.Notifications in Hyprland. The OSD shows volume, brightness and mic state for 1.2 seconds and never takes focus.",
    cols: "repeat(4, 1fr)",
    variants: [
      { name: "A / TICKET", verdict: "PICK", html: LD(() => notification("ticket", { w: 330 }), { pad: 12 }), note: "App and time in the header, summary in Geist, actions as cells." },
      { name: "B / STRIP", verdict: "PICK FOR LOW", html: LD(() => notification("strip", { w: 330 }), { pad: 12 }), note: "Low urgency: one line, no actions, gone after 3 seconds." },
      { name: "C / CRITICAL", verdict: "PICK", html: LD(() => notification("critical", { w: 330 }), { pad: 12 }), note: "The only place red fills a header. Stays until dismissed." },
      { name: "D / GROUPED", verdict: "PICK", html: LD(() => notification("stack", { w: 330 }), { pad: 12 }), note: "Same app stacks with a count. Click to expand." },
      { name: "E / OSD RULER", verdict: "PICK", html: LD(() => osd("ruler"), { pad: 12 }), note: "Tick scale plus dot-matrix value. Bottom center." },
      { name: "F / OSD DIAL", verdict: "ALT", html: LD(() => osd("dial"), { pad: 12 }), note: "Tick ring after the Scale card. Good, but bigger. Option for brightness on laptops." },
      { name: "G / OSD NUMERAL", verdict: "REJECT", html: LD(() => osd("numeral"), { pad: 12 }), note: "A number alone does not show where you are in the range." },
    ],
  }),

  lock: () => board({
    code: "06", title: "Lock screen",
    lede: "Built on WlSessionLock and PamContext. If the shell crashes, Hyprland keeps the session locked. Every label shows real data: host, user, uptime, battery, track. No decorative serial numbers.",
    cols: "1fr 1fr 1fr",
    variants: [
      { name: "A / POSTER", verdict: "PICK", html: `<div class="pair">${scaled(lockScreen("poster"), .29, "light")}${scaled(lockScreen("poster"), .29, "dark")}</div>`,
        note: "Editorial grid, stacked time, password as blocks. Works in both modes without changes." },
      { name: "B / TERRAIN", verdict: "ALT", html: `<div class="pair">${scaled(lockScreen("terrain"), .29, "light")}${scaled(lockScreen("terrain"), .29, "dark")}</div>`,
        note: "Generative wireframe block. Strong in dark, weak in light. The terrain could follow real data later (CPU history)." },
      { name: "C / CENTER", verdict: "REJECT", html: `<div class="pair">${scaled(lockScreen("center"), .29, "light")}${scaled(lockScreen("center"), .29, "dark")}</div>`,
        note: "The macOS default. Clean, but it looks like every other lock screen." },
    ],
  }),

  widgets: () => board({
    code: "07", title: "Widgets and wallpaper",
    lede: "Widgets sit on the background layer and hide when windows cover them. Each one must show live data. Line art from the pattern references is allowed only when it encodes a value.",
    cols: "repeat(3, 1fr)",
    variants: [
      { name: "A / CLOCK", verdict: "PICK", html: LDrow(() => clockWidget({ w: 250, size: 82 }), { pad: 14 }), note: "Large numerals, three captions. The main desktop anchor." },
      { name: "B / SYSTEM", verdict: "PICK", html: LDrow(() => readoutWidget({ w: 254 }), { pad: 14 }), note: "CPU and memory fill, temperature as a marker. Values in Doto." },
      { name: "C / NOW PLAYING", verdict: "PICK", html: LDrow(() => mediaWidget({ w: 250 }), { pad: 14 }), note: "Bar heights come from the audio level (cava), so the barcode is a real visualizer." },
      { name: "D / CALENDAR", verdict: "MOVE TO PANEL", html: LDrow(() => calendarWidget({ w: 250 }), { pad: 14 }), note: "Useful on demand, not all day. Opens from the clock in the bar." },
      { name: "E / DAY PROGRESS", verdict: "ALT", html: LDrow(() => dayWidget({ w: 250, h: 110 }), { pad: 14 }), note: "Leaning lines show how much of the day has passed. Real data, but low value." },
      { name: "F / WALLPAPER", verdict: "PICK NUMERAL", html: `<div class="pair" style="grid-template-columns:1fr 1fr">${scaled(`<div class="surface" style="width:1920px;height:1080px">${wallpaper("numeral")}</div>`, .148, "light")}${scaled(`<div class="surface" style="width:1920px;height:1080px">${wallpaper("terrain")}</div>`, .148, "dark")}</div>`,
        note: "Left: workspace numeral (pick). Right: terrain, kept for the dark lock screen option." },
    ],
  }),

  panels: () => board({
    code: "08", title: "Panels and session menu",
    lede: "Panels open under their bar readout. Quickshell has native modules for NetworkManager, Bluetooth, PipeWire, UPower and a polkit agent, so no helper daemons are needed.",
    cols: "repeat(4, 1fr)",
    variants: [
      { name: "A / NETWORK", verdict: "PICK", html: LD(networkPanel, { pad: 14 }), note: "Real interfaces from nmcli. Toggles are ON / OFF cells, not iOS switches." },
      { name: "B / AUDIO", verdict: "PICK", html: LD(audioPanel, { pad: 14 }), note: "Per-app volume from PipeWire streams, one ruler each." },
      { name: "C / SESSION", verdict: "PICK", html: LD(powerMenu, { pad: 14 }), note: "Includes SWITCH TO PLASMA. Reboot and shut down need a second Enter." },
      { name: "D / CALENDAR", verdict: "PICK", html: LD(() => card("PANEL / CALENDAR", calendarWidget({ w: 296 }), { w: 320, right: DATA.time }), { pad: 14 }), note: "The calendar widget, moved here from the desktop." },
    ],
  }),
};
