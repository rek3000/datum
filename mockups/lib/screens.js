// Full-screen compositions built only from picked variants.

function browserBody() {
  return `<div style="height:100%;display:flex;flex-direction:column">
    <div class="row" style="gap:10px;height:30px;padding:0 12px;border-bottom:1px solid var(--faint)"><span class="muted" style="font-size:10px">ZEN</span><span class="sans muted" style="font-size:12px">blood-lang.org</span></div>
    <div style="padding:40px 48px" class="sans">
      <div style="font-size:30px;font-weight:500;letter-spacing:-.02em;max-width:520px;line-height:1.1">Blood: a fast language for building anything</div>
      <div class="muted" style="font-size:14px;line-height:1.6;margin-top:14px;max-width:520px">Memory-safe with typed effects and built-in verification. No garbage collector. Early pre-alpha.</div>
      <div style="margin-top:28px;display:grid;gap:10px;max-width:520px">${[["ripgrep", 2.37], ["jq", 15], ["simdjson", 1.42], ["libdeflate", 1.38]].map(([n, x]) => `<div style="display:grid;grid-template-columns:110px 1fr 54px;align-items:center;gap:12px;font-size:12px"><span class="muted">${n}</span><span style="height:6px;background:var(--faint);position:relative"><i style="position:absolute;inset:0;width:${Math.min(100, x * 6.5)}%;background:var(--ink)"></i></span><span style="text-align:right">${x}×</span></div>`).join("")}</div>
    </div></div>`;
}

function desktop({ state = "work", notify = false, launcherOpen = false, panel = null, osdOn = false, ws = 3 } = {}) {
  // rest: empty workspace, widgets and the numeral are visible.
  // work: tiled windows cover the desktop, so widgets stay hidden (as in the real shell).
  const g = 12, top = 32 + g, tabH = 20, ghosttyW = 760;
  const winH = 1080 - top - tabH - g;
  const restLayer = `
    <div style="position:absolute;left:48px;top:84px">${clockWidget({ w: 430 })}</div>
    <div style="position:absolute;left:48px;top:470px">${readoutWidget({ w: 380 })}</div>
    <div style="position:absolute;left:48px;top:700px">${mediaWidget({ w: 380 })}</div>`;
  const workLayer = `
    <div style="position:absolute;left:${g}px;top:${top}px">${windowFrame("tab", { w: ghosttyW, h: winH, title: "ghostty", ws })}</div>
    <div style="position:absolute;left:${g * 2 + ghosttyW}px;top:${top + tabH}px">${windowFrame("border", { w: 1920 - ghosttyW - g * 3, h: winH, active: false, body: browserBody() })}</div>`;
  return `<div class="surface" style="width:1920px;height:1080px;overflow:hidden">
    ${wallpaper("numeral", ws)}
    ${state === "rest" ? restLayer : workLayer}
    <div style="position:absolute;left:0;top:0">${bar({ variant: "ruled", ws: "cells" })}</div>
    ${notify ? `<div style="position:absolute;right:${g}px;top:${top}px">${notification("ticket", { w: 340 })}</div>` : ""}
    ${panel ? `<div style="position:absolute;right:300px;top:38px">${panel}</div>` : ""}
    ${osdOn ? `<div style="position:absolute;left:50%;bottom:48px;transform:translateX(-50%)">${osd("ruler")}</div>` : ""}
    ${launcherOpen ? `<div style="position:absolute;inset:32px 0 0 0;background:color-mix(in srgb, var(--paper) 60%, transparent)"></div><div style="position:absolute;left:50%;top:220px;transform:translateX(-50%)">${launcher("menu", { w: 600 })}</div>` : ""}
  </div>`;
}

const SCREENS = {
  "rest-light": () => `<div class="light">${desktop({ state: "rest" })}</div>`,
  "rest-dark": () => `<div class="dark">${desktop({ state: "rest" })}</div>`,
  "work-light": () => `<div class="light">${desktop({ notify: true })}</div>`,
  "work-dark": () => `<div class="dark">${desktop({ launcherOpen: true })}</div>`,
  "panel-dark": () => `<div class="dark">${desktop({ panel: audioPanel(), osdOn: true })}</div>`,
  "lock-light": () => `<div class="light">${lockScreen("poster")}</div>`,
  "lock-dark": () => `<div class="dark">${lockScreen("poster")}</div>`,
  "system-sheet": () => `<div class="board"><div class="bhead"><span>DATUM / SYSTEM SHEET</span><span>PICKED VARIANTS ONLY</span><span>LIGHT + DARK</span><span>REV 0.2</span></div>
    <div style="display:grid;grid-template-columns:1fr 1fr;gap:20px;margin-top:20px">
      <div>${scaled(desktop({ state: "rest" }), .44, "light")}<div class="note" style="margin-top:6px">REST · LIGHT · EMPTY WORKSPACE, WIDGETS VISIBLE</div></div>
      <div>${scaled(desktop({ launcherOpen: true }), .44, "dark")}<div class="note" style="margin-top:6px">WORK · DARK · LAUNCHER OPEN</div></div>
      <div>${scaled(desktop({ notify: true }), .44, "light")}<div class="note" style="margin-top:6px">WORK · LIGHT · NOTIFICATION</div></div>
      <div>${scaled(lockScreen("poster"), .44, "dark")}<div class="note" style="margin-top:6px">LOCK · DARK</div></div>
    </div></div>`,
};
