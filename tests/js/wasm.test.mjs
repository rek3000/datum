// Tests for the browser build: site/wasm/datum_core.wasm, built from
// rust/datum-wasm. `make test` runs this with node after `make wasm`.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import assert from "node:assert/strict";

const here = dirname(fileURLToPath(import.meta.url));
let bytes;
try {
  bytes = readFileSync(join(here, "../../site/wasm/datum_core.wasm"));
} catch {
  console.log("skipping: site/wasm/datum_core.wasm is not built (run make wasm)");
  process.exit(0);
}
const { instance } = await WebAssembly.instantiate(bytes, {});
const core = instance.exports;
const encoder = new TextEncoder();
const decoder = new TextDecoder();

function call(name, text) {
  const data = encoder.encode(text);
  const ptr = core.alloc(data.length);
  new Uint8Array(core.memory.buffer, ptr, data.length).set(data);
  const out = core[name](ptr, data.length);
  const len = core.last_len();
  const json = JSON.parse(decoder.decode(new Uint8Array(core.memory.buffer, out, len)));
  core.dealloc(out, len);
  core.dealloc(ptr, data.length);
  return json;
}

let failed = 0;
function test(name, fn) {
  try { fn(); console.log("ok", name); }
  catch (e) { failed++; console.error("FAIL", name, "\n ", e.message); }
}

const palettes = JSON.parse(readFileSync(join(here, "../../site/palettes.json"), "utf8"));

test("the current palettes pass the browser check", () => {
  for (const mode of ["light", "dark"]) {
    const r = call("palette_check", JSON.stringify(palettes[mode]));
    assert.equal(r.ok, true, `${mode}: ${r.errors.join("; ")}`);
  }
});

test("a bad palette names the problem", () => {
  const p = { ...palettes.dark, paper: "black" };
  delete p.seam;
  const r = call("palette_check", JSON.stringify(p));
  assert.equal(r.ok, false);
  assert.ok(r.errors.some((e) => e.includes("paper")));
  assert.ok(r.errors.some((e) => e.includes("seam")));
});

test("contrast rows match the palettes", () => {
  const r = call("palette_contrast", JSON.stringify(palettes.dark));
  assert.equal(r.ok, true);
  const ink = r.rows.find((x) => x.label === "dark: ink on paper");
  assert.ok(ink && ink.ratio > 15);
});

test("the defaults validate, a bad value does not", () => {
  const d = call("defaults_json", "");
  assert.equal(d.version >= 1, true);
  assert.equal(call("settings_validate", JSON.stringify(d)).ok, true);
  const bad = { ...d, bar: { ...d.bar, shape: "ruler" } };
  const r = call("settings_validate", JSON.stringify(bad));
  assert.equal(r.ok, false);
  assert.ok(r.errors.some((e) => e.includes("bar.shape")));
});

if (failed) { console.error(`\n${failed} failed`); process.exit(1); }
console.log("wasm tests passed");
