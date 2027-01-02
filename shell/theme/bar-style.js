.pragma library
// Bar layout from bar.side and bar.shape; surfaces read the fields.
function barStyle(side, shape) {
  const left = side === "left";
  const floating = !left && shape === "floating";
  return {
    side: left ? "left" : "top", left, floating,
    height: 40, width: 56,
    spacing: floating ? 10 : 14,
    title: !left && !floating,
  };
}
