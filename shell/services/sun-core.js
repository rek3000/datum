.pragma library
// Sunrise and sunset math (NOAA's simple solar formula), pure functions.

function parseZone(text) {
  const p = String(text ?? "").trim().split(" ");
  const m = (p[0] ?? "").match(/^([+-]\d{2})(\d{2})(\d{2})?([+-]\d{3})(\d{2})(\d{2})?$/);
  if (!m) return null;
  const dms = (d, mi, s) => { const sign = d.startsWith("-") ? -1 : 1; return sign * (Math.abs(parseInt(d)) + parseInt(mi) / 60 + parseInt(s || 0) / 3600); };
  const zone = p[1] ?? "";
  return { lat: dms(m[1], m[2], m[3]), lon: dms(m[4], m[5], m[6]), zone, place: zone.split("/").pop().replace(/_/g, " ") };
}

// The sun's declination (radians) and the equation of time (minutes) for a day.
function solar(date) {
  const start = new Date(date.getFullYear(), 0, 0);
  const n = Math.floor((date - start) / 86400000);
  const g = 2 * Math.PI / 365 * (n - 1 + 0.5);
  const eqt = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
  const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
  return { decl, eqt };
}

// Minutes after local midnight, or -1 (polar day or night).
function event(date, rising, lat, lon) {
  const rad = Math.PI / 180;
  const { decl, eqt } = solar(date);
  const cosH = Math.cos(90.833 * rad) / (Math.cos(lat * rad) * Math.cos(decl)) - Math.tan(lat * rad) * Math.tan(decl);
  if (cosH < -1 || cosH > 1) return -1;
  const ha = Math.acos(cosH) / rad;
  const utc = 720 - 4 * (lon + (rising ? ha : -ha)) - eqt;     // minutes, UTC
  return ((utc - date.getTimezoneOffset()) % 1440 + 1440) % 1440;
}

function hm(m) { return m < 0 ? "--" : String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }
