// Pure cores: display geometry, sun math and bar style. No QML, no display.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import assert from "node:assert/strict";

const here = dirname(fileURLToPath(import.meta.url));
const Geo = (() => {
  const src = readFileSync(join(here, "../../shell/services/display-geometry.js"), "utf8").replace(/^\s*\.pragma\s+\w+\s*$/m, "");
  return new Function(src + "; return {parseMode,modes,resolutions,rates,nearest,rateText,scales,sameScale,isOn,logical,rect,overlap,covers,touches,gap,snap,repair,edited,beside,sideOf,places,placeIndex,sized,movesOnly,safe,same,rule};")();
})();
const Sun = (() => {
  const src = readFileSync(join(here, "../../shell/services/sun-core.js"), "utf8").replace(/^\s*\.pragma\s+\w+\s*$/m, "");
  return new Function(src + "; return {parseZone,event,hm,position,heading,coords};")();
})();
const Rules = (() => {
  const src = readFileSync(join(here, "../../shell/services/notif-rules.js"), "utf8").replace(/^\s*\.pragma\s+\w+\s*$/m, "");
  return new Function(src + "; return {minutes,inSchedule,reason,push,appsOf,logText};")();
})();
const Bar = (() => {
  const src = readFileSync(join(here, "../../shell/theme/bar-style.js"), "utf8").replace(/^\s*\.pragma\s+\w+\s*$/m, "");
  return new Function(src + "; return {barStyle};")();
})();

let failed = 0;
function test(name, fn) {
  try { fn(); console.log("ok", name); }
  catch (e) { failed++; console.error("FAIL", name, "\n ", e.message); }
}

const screen = (name, x, y, w = 1920, h = 1080, extra = {}) => ({
  name, width: w, height: h, refresh: 60, scale: 1, x, y, transform: 0, disabled: false, mirror: "", modes: [], ...extra,
});

test("modes and scales", () => {
  const m = screen("A", 0, 0, 1920, 1080, { modes: ["1920x1080@60.00Hz", "1920x1080@59.94Hz", "2560x1440@60.00Hz", "1920x1080@60.00Hz"] });
  assert.deepEqual(Geo.parseMode("1920x1080@100.00Hz"), { w: 1920, h: 1080, r: 100 });
  assert.equal(Geo.parseMode("junk"), null);
  assert.deepEqual(Geo.modes(m).map((p) => `${p.w}x${p.h}@${p.r}`), ["2560x1440@60", "1920x1080@60", "1920x1080@59.94"]);
  assert.deepEqual(Geo.resolutions(m), [{ w: 2560, h: 1440 }, { w: 1920, h: 1080 }]);
  assert.deepEqual(Geo.rates(m, 1920, 1080), [60, 59.94]);
  assert.equal(Geo.nearest([60, 59.94, 59.88], 60.056), 60);
  assert.equal(Geo.rateText(60), "60 Hz");
  assert.equal(Geo.rateText(59.94), "59.94 Hz");
  assert.ok(Geo.scales(screen("A", 0, 0)).includes(1.25));
  assert.ok(Geo.scales(screen("A", 0, 0)).includes(1));
  assert.equal(Geo.sameScale(1.25, 1.2501), true);
  assert.equal(Geo.scales(screen("A", 0, 0, 640, 480)).every((s) => s <= 1), true);
});

test("logical geometry and overlap", () => {
  const a = screen("A", 0, 0, 1920, 1080, { scale: 2 });
  assert.deepEqual(Geo.logical(a), { w: 960, h: 540 });
  assert.deepEqual(Geo.logical({ ...a, transform: 1 }), { w: 540, h: 960 });
  assert.equal(Geo.isOn(a), true);
  assert.equal(Geo.isOn({ ...a, mirror: "B" }), false);
  assert.equal(Geo.covers({ x: 0, y: 0, w: 10, h: 10 }, { x: 5, y: 5, w: 10, h: 10 }), true);
  assert.equal(Geo.touches({ x: 0, y: 0, w: 10, h: 10 }, { x: 10, y: 2, w: 10, h: 10 }), true);
  assert.equal(Geo.gap({ x: 0, y: 0, w: 10, h: 10 }, { x: 13, y: 14, w: 10, h: 10 }), 5);
});

test("snap, repair, edited, beside", () => {
  const a = screen("A", 0, 0, 1000, 500);
  const b = screen("B", 1200, 20, 800, 400);
  const at = Geo.snap(b, { x: 1005, y: 20 }, [a], 10);
  assert.deepEqual(at, { x: 1000, y: 20 });
  const overlap = Geo.repair([screen("A", 0, 0, 1000, 500), screen("B", 0, 0, 1000, 500)], "A", "B");
  assert.equal(Geo.covers(Geo.rect(overlap[0]), Geo.rect(overlap[1])), false);
  assert.equal(Geo.edited(overlap, "B", { disabled: true }, "A").length, 2);
  const hidden = Geo.edited([screen("A", 0, 0), screen("B", 0, 0)], "A", { disabled: true }, "A");
  assert.equal(hidden[1].x, 0);
  assert.equal(Geo.edited([screen("A", 0, 0)], "A", { disabled: true }, "A"), null);
  assert.deepEqual(Geo.beside([screen("A", 0, 0, 1000, 500), screen("B", 0, 0, 800, 400)], "B", "A", "right"), { x: 1000, y: 0 });
  assert.deepEqual(Geo.sideOf([screen("A", 0, 0, 1000, 500), screen("B", 1000, 0, 800, 400)], "B"), { other: "A", side: "right" });
  assert.equal(Geo.placeIndex([screen("A", 0, 0, 1000, 500), screen("B", 1000, 0, 800, 400)], "B") !== -1, true);
  assert.deepEqual(Geo.sized(screen("A", 0, 0, 1920, 1080, { modes: ["2560x1440@120.00Hz", "1920x1080@60.00Hz"] }), { w: 2560, h: 1440 }), { width: 2560, height: 1440, refresh: 120 });
});

test("safe, same and rule", () => {
  const live = [screen("A", 0, 0, 1000, 500), screen("B", 1000, 0, 800, 400)];
  const moved = [{ ...live[0], x: 100 }, { ...live[1], x: 1100 }];
  assert.equal(Geo.movesOnly(moved, live), true);
  assert.equal(Geo.safe(moved, live), true);
  assert.equal(Geo.same(moved, live), true);
  assert.equal(Geo.same([{ ...live[0] }, { ...live[1], x: 1300 }], live), false);
  const resized = [{ ...live[0], width: 1280 }, { ...live[1], x: 1280 }];
  assert.equal(Geo.safe(resized, live), false);
  assert.equal(Geo.safe([{ ...live[0], disabled: true }, { ...live[1], disabled: true }], live), false);
  assert.match(Geo.rule(live[0]), /^hl\.monitor\(\{ output = "A", disabled = false, mode = "1000x500@60"/);
  assert.match(Geo.rule({ ...live[0], disabled: true }), /disabled = true/);
  assert.match(Geo.rule({ ...live[0], vrrRule: 2 }), /vrr = 2/);
});

test("sun math", () => {
  const z = Sun.parseZone("+1045+10640 Asia/Ho_Chi_Minh");
  assert.ok(Math.abs(z.lat - 10.75) < 0.001 && Math.abs(z.lon - 106.6667) < 0.001);
  assert.equal(z.place, "Ho Chi Minh");
  assert.equal(Sun.parseZone("nonsense"), null);
  const date = new Date(2027, 5, 21);
  const rise = Sun.event(date, true, 10.75, 106.67);
  const set = Sun.event(date, false, 10.75, 106.67);
  const day = ((set - rise) + 1440) % 1440;
  assert.ok(rise >= 0 && rise < 1440 && set >= 0 && set < 1440);
  assert.ok(day > 600 && day < 900, `day length ${day}`);
  assert.equal(Sun.event(date, true, 89, 0), -1);
  assert.equal(Sun.hm(-1), "--");
  assert.equal(Sun.hm(65), "01:05");
});

test("sun position", () => {
  const utc = (h, m = 0) => new Date(Date.UTC(2026, 5, 21, h, m));
  // The equator at June noon: the sun is 90 - declination up, due north.
  const noon = Sun.position(utc(12), 0, 0);
  assert.ok(Math.abs(noon.elev - 66.5) < 1, `elevation ${noon.elev}`);
  assert.ok(noon.azim < 5 || noon.azim > 355, `azimuth ${noon.azim}`);
  // Morning is east, afternoon is west, and the afternoon is a little higher.
  const morning = Sun.position(utc(9), 0, 0), evening = Sun.position(utc(15), 0, 0);
  assert.ok(morning.azim > 45 && morning.azim < 90, `morning ${morning.azim}`);
  assert.ok(evening.azim > 270 && evening.azim < 315, `evening ${evening.azim}`);
  assert.ok(morning.elev > 30 && morning.elev < 60);
  // London at June noon: high, and due south.
  const london = Sun.position(utc(12), 51.5, -0.12);
  assert.ok(Math.abs(london.elev - 62) < 1.5, `london ${london.elev}`);
  assert.ok(Math.abs(london.azim - 180) < 5, `london ${london.azim}`);
  // Sydney in June: low, and north of the station.
  const sydney = Sun.position(new Date(Date.UTC(2026, 5, 21, 2)), -33.9, 151.2);
  assert.ok(sydney.elev > 25 && sydney.elev < 40, `sydney ${sydney.elev}`);
  assert.ok(sydney.azim < 10 || sydney.azim > 350, `sydney ${sydney.azim}`);
  // Night is below the horizon.
  assert.ok(Sun.position(utc(0), 51.5, -0.12).elev < 0);
  assert.equal(Sun.heading(0), "N");
  assert.equal(Sun.heading(46), "NE");
  assert.equal(Sun.heading(180), "S");
  assert.equal(Sun.heading(269), "W");
  assert.equal(Sun.heading(-10), "N");
  assert.equal(Sun.coords(10.7513, 106.6667), "10.75°N 106.67°E");
  assert.equal(Sun.coords(-33.9, -70.6), "33.90°S 70.60°W");
});

test("quiet rules and history", () => {
  assert.equal(Rules.minutes("22:30"), 1350);
  assert.equal(Number.isNaN(Rules.minutes("nope")), true);
  const at = (h, m = 0) => new Date(2027, 0, 1, h, m);
  assert.equal(Rules.inSchedule(at(23), "22:00", "07:00"), true);
  assert.equal(Rules.inSchedule(at(6, 59), "22:00", "07:00"), true);
  assert.equal(Rules.inSchedule(at(7), "22:00", "07:00"), false);
  assert.equal(Rules.inSchedule(at(12), "13:00", "14:00"), false);
  assert.equal(Rules.inSchedule(at(12), undefined, "14:00"), false);
  const off = { sharing: true, mirrored: true, fullscreen: true, autoSharing: false, autoMirror: false, autoFullscreen: false };
  assert.equal(Rules.reason({ ...off, focus: true }), "Focus");
  assert.equal(Rules.reason(off), "");
  assert.equal(Rules.reason({ ...off, autoFullscreen: true }), "Fullscreen");
  assert.equal(Rules.reason({ ...off, autoMirror: true }), "Screens mirrored");
  assert.equal(Rules.reason({ ...off, schedule: true }), "Schedule");
  const list = Rules.push([{ no: 2 }, { no: 1 }], { no: 3 }, 2);
  assert.deepEqual(list.map((h) => h.no), [3, 2]);
  assert.deepEqual(Rules.appsOf([{ app: "A" }, { app: "B", system: true }, { app: "A" }]), ["A"]);
  assert.equal(Rules.logText([{ no: 7, app: "Power", summary: "On battery", time: 0 }], () => "22:41"), "007 22:41 Power  On battery");
});

test("bar style", () => {
  assert.deepEqual(Bar.barStyle("top", "bar"), { side: "top", left: false, floating: false, height: 40, width: 56, spacing: 14, title: true });
  assert.deepEqual(Bar.barStyle("top", "floating"), { side: "top", left: false, floating: true, height: 40, width: 56, spacing: 10, title: false });
  assert.deepEqual(Bar.barStyle("left", "floating"), { side: "left", left: true, floating: false, height: 40, width: 56, spacing: 14, title: false });
});

if (failed) { console.error(`\n${failed} failed`); process.exit(1); }
console.log("core tests passed");
