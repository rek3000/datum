-- Monitors on the MSI Bravo 15. HDMI-A-1 (RX 5500M) is the main screen at
-- 100 Hz; the laptop panel sits to its left. Unknown outputs fall back to
-- preferred settings.
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@100", position = "0x0",     scale = 1 })
hl.monitor({ output = "eDP-1",    mode = "1920x1080@60",  position = "-1280x0", scale = 1.5 })

-- Anything else (projectors, other screens): preferred mode, placed
-- automatically. Must come after the specific rules above.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
