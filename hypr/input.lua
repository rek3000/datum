-- Pointer settings ported from Plasma (~/.config/kcminputrc), so the mouse
-- feels the same in both sessions. Plasma's PointerAcceleration maps 1:1 to
-- Hyprland's sensitivity (both are libinput's -1..1 speed), and
-- PointerAccelerationProfile=1 is libinput's flat profile.
-- Keyboard repeat is left at the defaults, which match Plasma's (600 ms, 25/s).

hl.config({
    input = {
        accel_profile = "flat",   -- Plasma: flat for every mouse
        sensitivity = 0,
        touchpad = {
            tap_to_click = true,           -- TapToClick=true
            disable_while_typing = false,  -- DisableWhileTyping=false
            natural_scroll = false,
        },
    },
})

-- Per-device speeds. Hyprland names are lowercase with dashes; a "-1" suffix
-- appears when one USB receiver exposes several devices with the same name.
local mice = {
    -- Beken USB Gaming Mouse: PointerAcceleration=-0.200
    { "beken-usb-gaming-mouse", -0.2 },
    { "beken-usb-gaming-mouse-1", -0.2 },
    -- Beken 2.4G Wireless Device: -0.200
    { "beken-2.4g-wireless-device", -0.2 },
    { "beken-2.4g-wireless-device-1", -0.2 },
    -- X6 Mouse2 Mouse: 0.000
    { "x6-mouse2-mouse", 0.0 },
    -- Touchpad's pointer node (PNP0C50 06CB:7E7E Mouse): -0.200
    { "pnp0c50:0e-06cb:7e7e-mouse", -0.2 },
}
for _, m in ipairs(mice) do
    hl.device({ name = m[1], sensitivity = m[2], accel_profile = "flat" })
end

-- Touchpad: PointerAcceleration=0.200 with Plasma's default (adaptive) profile.
hl.device({ name = "pnp0c50:0e-06cb:7e7e-touchpad", sensitivity = 0.2, accel_profile = "adaptive" })
