// Palette check page. Loads site/wasm/datum_core.wasm (rust/datum-wasm) and
// calls the same palette and schema checks as datumctl. No dependencies.
const encoder = new TextEncoder();
const decoder = new TextDecoder();

let core = null;

async function loadCore() {
  if (core) return core;
  const res = await fetch("/wasm/datum_core.wasm");
  if (!res.ok) throw new Error("the checker did not load (" + res.status + ")");
  const { instance } = await WebAssembly.instantiate(await res.arrayBuffer(), {});
  core = instance.exports;
  return core;
}

function call(name, text) {
  const bytes = encoder.encode(text);
  const ptr = core.alloc(bytes.length);
  new Uint8Array(core.memory.buffer, ptr, bytes.length).set(bytes);
  const out = core[name](ptr, bytes.length);
  const len = core.last_len();
  const json = JSON.parse(decoder.decode(new Uint8Array(core.memory.buffer, out, len)));
  core.dealloc(out, len);
  core.dealloc(ptr, bytes.length);
  return json;
}

function el(tag, cls, text) {
  const node = document.createElement(tag);
  if (cls) node.className = cls;
  if (text !== undefined) node.textContent = text;
  return node;
}

function renderResult(target, ok, errors) {
  target.replaceChildren();
  target.append(el("p", "status " + (ok ? "ok" : "bad"), ok ? "Valid" : "Problems found"));
  if (errors && errors.length) {
    const list = el("ul", "errors");
    for (const e of errors) list.append(el("li", "", e));
    target.append(list);
  }
}

function renderContrast(target, rows, error) {
  if (error) { target.append(el("p", "status bad", error)); return; }
  if (!rows.length) return;
  const table = el("table", "table");
  const head = el("tr");
  head.append(el("th", "", "Pair"), el("th", "", "Ratio"), el("th", "", "Needs 4.5"));
  const thead = el("thead"); thead.append(head);
  const body = el("tbody");
  for (const row of rows) {
    const tr = el("tr");
    tr.append(el("td", "", row.label.replace(/^[a-z]+: /, "")), el("td", "", row.ratio.toFixed(2)), el("td", "", row.ratio >= 4.5 ? "Pass" : "Below"));
    body.append(tr);
  }
  table.append(thead, body);
  target.append(el("h3", "table-head", "Contrast"));
  target.append(table);
}

const paletteBox = document.getElementById("palette");
const settingsBox = document.getElementById("settings");
const paletteResult = document.getElementById("palette-result");
const settingsResult = document.getElementById("settings-result");

let palettes = null;

async function palettesFile() {
  if (palettes) return palettes;
  const res = await fetch("/palettes.json");
  if (!res.ok) throw new Error("no palettes to load");
  palettes = await res.json();
  return palettes;
}

async function loadPalette(mode) {
  try {
    const p = await palettesFile();
    paletteBox.value = JSON.stringify(p[mode], null, 2) + "\n";
    paletteResult.replaceChildren();
  } catch (e) {
    paletteResult.replaceChildren(el("p", "status bad", e.message));
  }
}

async function checkPalette() {
  try {
    await loadCore();
    const text = paletteBox.value;
    const res = call("palette_check", text);
    renderResult(paletteResult, res.ok, res.errors);
    const contrast = call("palette_contrast", text);
    if (contrast.ok) renderContrast(paletteResult, contrast.rows, "");
    else if (contrast.error) renderContrast(paletteResult, [], contrast.error);
  } catch (e) {
    renderResult(paletteResult, false, [e.message]);
  }
}

async function checkSettings() {
  try {
    await loadCore();
    const res = call("settings_validate", settingsBox.value);
    renderResult(settingsResult, res.ok, res.errors);
  } catch (e) {
    renderResult(settingsResult, false, [e.message]);
  }
}

async function loadDefaults() {
  try {
    await loadCore();
    settingsBox.value = JSON.stringify(call("defaults_json", ""), null, 2) + "\n";
    settingsResult.replaceChildren();
  } catch (e) {
    settingsResult.replaceChildren(el("p", "status bad", e.message));
  }
}

document.getElementById("load-light").addEventListener("click", () => loadPalette("light"));
document.getElementById("load-dark").addEventListener("click", () => loadPalette("dark"));
document.getElementById("check-palette").addEventListener("click", checkPalette);
document.getElementById("check-settings").addEventListener("click", checkSettings);
document.getElementById("load-defaults").addEventListener("click", loadDefaults);

loadPalette("dark");
