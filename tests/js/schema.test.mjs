// Schema tests for the generated shell/theme/settings-schema.js.
// `make test` runs this with node. No QML, no display.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import assert from "node:assert/strict";

const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "../../shell/theme/settings-schema.js"), "utf8")
  .replace(/^\s*\.pragma\s+\w+\s*$/m, "");
const api = new Function(src + "; return {KEYS, VERSION, defaults, validate, check, getPath, setPath, normalise, migrate, invariants};")();

let failed = 0;
function test(name, fn) {
  try { fn(); console.log("ok", name); }
  catch (e) { failed++; console.error("FAIL", name, "\n ", e.message); }
}

test("every default passes its own check", () => {
  for (const path of Object.keys(api.KEYS)) {
    const spec = api.KEYS[path];
    const r = api.check(spec.kind, spec.default);
    assert.ok(r.ok, `${path}: ${r.error}`);
  }
  assert.equal(api.invariants(api.defaults()), "");
});

test("schema has the keys the pages write", () => {
  for (const k of ["tour.done", "startup.apps", "input.devices", "input.touchpad", "input.repeatDelay",
                   "input.repeatRate", "bar.shape", "bar.side", "desktop.wallpaper", "desktop.scrim"])
    assert.ok(k in api.KEYS, `missing ${k}`);
});

test("types and ranges are enforced", () => {
  assert.equal(api.validate("bar.shape", "ruler").ok, false);
  assert.equal(api.validate("bar.shape", "floating").ok, true);
  assert.equal(api.validate("power.low", 200).ok, false);
  assert.equal(api.validate("power.low", "15").ok, false);
  assert.equal(api.validate("desktop.clock", 1).ok, false);
  assert.equal(api.validate("notifications.muted", ["a", 2]).ok, false);
  assert.equal(api.validate("input.devices", {mouse: {speed: 2, profile: "adaptive"}}).ok, false);
  assert.equal(api.validate("input.devices", {mouse: {speed: 0.2, profile: "flat"}}).ok, true);
  assert.equal(api.validate("startup.apps", [{cmd: "firefox", on: true}]).ok, true);
  assert.equal(api.validate("startup.apps", [{cmd: "firefox", on: true, extra: 1}]).ok, false);
  assert.equal(api.validate("nope.key", 1).ok, false);
});

test("defaults fill what a file leaves out, bad values fall back", () => {
  const doc = {version: 1, bar: {shape: "ruler"}, power: {low: 20}};
  const n = api.normalise(doc);
  assert.equal(api.getPath(n, "bar.shape"), "bar");
  assert.equal(api.getPath(n, "power.low"), 20);
  assert.equal(api.getPath(n, "tour.done"), false);
  assert.equal(api.getPath(n, "desktop.wallpaper"), "");
});

test("whole-file rules", () => {
  const d = api.defaults();
  api.setPath(d, "power.low", 3);
  api.setPath(d, "power.critical", 5);
  assert.match(api.invariants(d), /power\.critical/);
  const t = api.defaults();
  api.setPath(t, "notifications.schedule.from", "25:00");
  assert.match(api.invariants(t), /HH:MM/);
});

test("migrate accepts a missing version", () => {
  const m = api.migrate({});
  assert.equal(m.version, api.VERSION);
});

if (failed) { console.error(`\n${failed} failed`); process.exit(1); }
console.log("schema tests passed");
