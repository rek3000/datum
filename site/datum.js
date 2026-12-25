// Light and dark switch, and the copy button. The page works without this file.
const root = document.documentElement;
const systemDark = matchMedia("(prefers-color-scheme: dark)");
try { const m = localStorage.getItem("mode"); if (m === "light" || m === "dark") root.dataset.mode = m; } catch {}

addEventListener("DOMContentLoaded", () => {
  const mode = document.getElementById("mode");
  const isDark = () => (root.dataset.mode ?? (systemDark.matches ? "dark" : "light")) === "dark";
  const label = () => { mode.textContent = isDark() ? "Light mode" : "Dark mode"; };
  mode.addEventListener("click", () => {
    root.dataset.mode = isDark() ? "light" : "dark";
    try { localStorage.setItem("mode", root.dataset.mode); } catch {}
    label();
  });
  systemDark.addEventListener("change", label);
  label();
  mode.hidden = false;

  const copy = document.getElementById("copy");
  if (!navigator.clipboard) return;
  copy.hidden = false;
  copy.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(document.getElementById("cmd").textContent);
      copy.textContent = "Copied";
    } catch { copy.textContent = "Copy failed"; }
    setTimeout(() => { copy.textContent = "Copy"; }, 2000);
  });
});
