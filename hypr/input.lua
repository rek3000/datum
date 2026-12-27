-- Input defaults. Speed and acceleration stay at libinput's defaults, so any
-- mouse and touchpad works. Settings > Input changes them per device.
hl.config({
    input = {
        touchpad = {
            tap_to_click = true,
        },
    },
})

-- A tiled window that is dragged stays where it was grabbed. By default
-- Hyprland puts its middle under the pointer. Older versions lack the option.
if hl.get_config("binds.drag_center_window") ~= nil then
    hl.config({ binds = { drag_center_window = false } })
end
-- A window lifts after 4 pixels, so a click on its title tab does not move it.
hl.config({ binds = { drag_threshold = 4 } })
