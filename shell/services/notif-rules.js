.pragma library
// Do-not-disturb rules and history shaping, no QML.

// "22:30" in minutes after midnight, or NaN.
function minutes(text) {
  const p = String(text ?? "").split(":");
  const h = parseInt(p[0], 10), m = parseInt(p[1] ?? "0", 10);
  return isNaN(h) ? NaN : h * 60 + (isNaN(m) ? 0 : m);
}

// The window may cross midnight ("22:00" to "07:00").
function inSchedule(now, from, to) {
  const m = now.getHours() * 60 + now.getMinutes();
  const f = minutes(from), e = minutes(to);
  if (isNaN(f) || isNaN(e)) return false;
  return f <= e ? (m >= f && m < e) : (m >= f || m < e);
}

// The first reason that applies, in order, or "".
function reason(s) {
  if (s.focus) return "Focus";
  if (s.sharing && s.autoSharing) return "Screen sharing";
  if (s.mirrored && s.autoMirror) return "Screens mirrored";
  if (s.fullscreen && s.autoFullscreen) return "Fullscreen";
  if (s.schedule) return "Schedule";
  return "";
}

// Newest first, capped.
function push(list, entry, max) {
  return [entry].concat(list).slice(0, max);
}

function appsOf(list) {
  return [...new Set(list.filter((h) => !h.system).map((h) => h.app))];
}

function logText(list, clock) {
  return list.map((h) => String(h.no).padStart(3, "0") + " " + clock(h.time) + " " + h.app + "  " + h.summary).join("\n");
}
