.pragma library
// Corner-marked frames for read-outs, drawn in dots: a hardware module look
// (see the micrographics references). All grids are lists of text rows for
// Dots.qml: # ink, o ink muted, - dim, . empty.

// A frame with only its corners drawn, w x h. Returns rows of chars.
function corners(w, h, ink) {
  ink = ink || "#";
  const g = Array.from({ length: h }, () => new Array(w).fill("."));
  const arm = Math.min(3, Math.floor(Math.min(w, h) / 2));
  const put = (x, y) => { if (y >= 0 && y < h && x >= 0 && x < w) g[y][x] = ink; };
  for (let i = 0; i < arm; i++) { put(i, 0); put(0, i); put(w - 1 - i, 0); put(w - 1, i); put(i, h - 1); put(0, h - 1 - i); put(w - 1 - i, h - 1); put(w - 1, h - 1 - i); }
  return g;
}

// A leader line from (x0, y0) to (x1, y1) in an L shape, ending in a tick.
// Returns nothing; stamps into g (a char grid).
function leader(g, x0, y0, x1, y1, ink) {
  ink = ink || "-";
  const put = (x, y) => { if (y >= 0 && y < g.length && x >= 0 && x < g[0].length) g[y][x] = ink; };
  const a = Math.min(x0, x1), b = Math.max(x0, x1);
  for (let x = a; x <= b; x++) put(x, y0);
  const c = Math.min(y0, y1), d = Math.max(y0, y1);
  for (let y = c; y <= d; y++) put(x1, y);
  put(x1 - 1, y1); put(x1 + 1, y1); put(x1, y1 - 1); put(x1, y1 + 1);
}

// A bar chart of dot columns with tiny labels above: the dot-matrix data
// look. values: numbers, newest last. w x h chars. One accent column: the
// newest. Returns rows.
function columns(w, h, values, opts) {
  opts = opts || {};
  const g = Array.from({ length: h }, () => new Array(w).fill("."));
  const n = values.length;
  const max = opts.max || Math.max(1, ...values);
  for (let i = 0; i < n; i++) {
    const x = Math.round(i * (w - 1) / Math.max(1, n - 1));
    const v = Math.max(0, Math.min(h - 1, Math.round(values[i] / max * (h - 2))));
    for (let y = 0; y <= v; y++) g[h - 1 - y][x] = i === n - 1 ? "#" : "o";
  }
  return g.map((r) => r.join(""));
}

