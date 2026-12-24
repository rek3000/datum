-- Idle inhibit for games. Games read the controller, which the compositor
-- does not count as activity, and most games (Proton, XWayland) never ask to
-- keep the screen on. Without this rule the shell dims, locks and turns the
-- screen off in the middle of a game. A game keeps the screen on while it
-- has focus, windowed or fullscreen; switch away and the idle timers run.
-- Video players and browsers ask for this themselves.
hl.window_rule({
  name  = "datum-idle-games",
  match = { class = "^(steam_app_.*|gamescope|Minecraft.*|org\\.prismlauncher\\..*|retroarch|com\\.libretro\\.RetroArch)$" },
  idle_inhibit = "focus",
})
