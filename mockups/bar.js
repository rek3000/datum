// Injects the DATUM bar so every mockup shares one definition.
(function () {
  const ws = window.DATUM_WS || [["01", "occ"], ["02", "occ"], ["03", "active"], ["05", "occ"]];
  const title = window.DATUM_TITLE || "nvim — ~/Projects/personal/desktop/datum";
  const icon = (d) => `<span class="cell"><svg viewBox="0 0 16 16">${d}</svg></span>`;
  const cells = ws.map(([n, s]) => `<span class="cell ${s === "active" ? "active" : s === "empty" ? "empty" : ""}">${n}</span>`).join("");
  const bar = document.createElement("div");
  bar.className = "bar";
  bar.innerHTML = `
    <div class="left">
      <span class="mark"><i></i><i></i><i></i><i></i></span>
      <span style="font-weight:500">DATUM</span>
      <span class="sep"></span>
      <span style="display:flex;gap:2px">${cells}</span>
    </div>
    <div class="center" style="display:flex;gap:10px;align-items:baseline">
      <span class="muted">WIN</span><span class="sans" style="font-size:12px">${title}</span>
    </div>
    <div class="right">
      <span class="tray">
        ${icon('<rect x="2" y="3" width="12" height="10"/><path d="M2 6h12"/>')}
        <span class="cell attn"><svg viewBox="0 0 16 16"><circle cx="8" cy="8" r="5.5"/><path d="M8 5v3l2 2"/></svg></span>
        ${icon('<path d="M3 8h10M8 3v10"/>')}
        ${icon('<path d="M4 12l4-8 4 8z"/>')}
      </span>
      <span class="sep"></span>
      <span class="kv"><span class="k">NET</span><span>WLAN0</span></span>
      <span class="kv"><span class="k">VOL</span><span>62</span></span>
      <span class="kv"><span class="k">BAT</span><span>81</span></span>
      <span class="sep"></span>
      <span class="kv"><span class="k">THU</span><span>24.12.26</span></span>
      <span style="font-weight:500">12:30</span>
    </div>`;
  document.body.prepend(bar);
})();
