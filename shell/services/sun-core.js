.pragma library
// Sunrise, sunset and sun position (NOAA's simple solar formula), pure
// functions.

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

// Where the sun is now: elevation above the horizon and azimuth from north,
// clockwise, both in degrees. Elevation below 0 is night.
function position(date, lat, lon) {
  const rad = Math.PI / 180, deg = 180 / Math.PI;
  const { decl, eqt } = solar(date);
  const utc = date.getUTCHours() * 60 + date.getUTCMinutes() + date.getUTCSeconds() / 60;
  const tst = ((utc + eqt + 4 * lon) % 1440 + 1440) % 1440;    // true solar time
  let ha = tst / 4 - 180;                                      // hour angle, degrees
  if (ha < -180) ha += 360;
  const phi = lat * rad, d = decl, h = ha * rad;
  const elev = Math.asin(Math.sin(phi) * Math.sin(d) + Math.cos(phi) * Math.cos(d) * Math.cos(h)) * deg;
  const south = Math.atan2(Math.sin(h), Math.cos(h) * Math.sin(phi) - Math.tan(d) * Math.cos(phi)) * deg;
  return { elev, azim: ((south + 180) % 360 + 360) % 360 };
}

function hm(m) { return m < 0 ? "--" : String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }

// Compass name of an azimuth: 16 points, so "SSE".
function heading(deg) {
  const names = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"];
  return names[((Math.round(deg / 22.5) % 16) + 16) % 16];
}

// "10.82°N 106.63°E", for a station read-out.
function coords(lat, lon) {
  const f = (v, a, b) => Math.abs(v).toFixed(2) + "°" + (v < 0 ? b : a);
  return f(lat, "N", "S") + " " + f(lon, "E", "W");
}
