-- Optional preset for a HyprGlass v1.2+ build matching the running compositor.
local glass = hl.plugin.hyprglass
if not glass then return end

glass.config({
    enabled = false,
    default_preset = "caelestia-shell",
    layers = { enabled = false, live_resample_fps = 30 },
})

glass.preset("caelestia-shell", {
    inherits = "pomme",
    blur_strength = 0.45,
    blur_iterations = 2,
    edge_thickness_px = 8,
    refraction_strength = 0.78,
    chromatic_aberration = 0.58,
    fresnel_strength = 0.50,
    fresnel_tint = 0.75,
    bevel_strength = 0.35,
    bevel_size = 3,
    tint_color = 0x10182000,
    adaptive_dim = 0.18,
})

glass.preset("caelestia-readable", {
    inherits = "caelestia-shell",
    blur_strength = 0.82,
    edge_thickness_px = 5,
    refraction_strength = 0.45,
    chromatic_aberration = 0.25,
    adaptive_dim = 0.27,
})

local surface = {
    preset = "caelestia-shell",
    mask_mode = "contour",
    mask_threshold = 0.38,
    mask_feather = 0.055,
}

glass.layer("caelestia-drawers", surface)
glass.layer("caelestia-dock", {
    preset = surface.preset,
    mask_mode = surface.mask_mode,
    mask_threshold = surface.mask_threshold,
    mask_feather = surface.mask_feather,
    popups = { enabled = true, mask_mode = "contour" },
})
glass.layer("caelestia-switcher", surface)
glass.layer("caelestia-monitor-profiles", surface)
glass.layer("caelestia-desktop-lyrics", surface)
glass.layer("caelestia-spotlight", {
    preset = "caelestia-readable",
    mask_mode = surface.mask_mode,
    mask_threshold = surface.mask_threshold,
    mask_feather = surface.mask_feather,
})

-- Nexus is a regular toplevel. Only tag the shell's own settings window.
function caelestia_set_shell_glass(active)
    if hl.plugin.hyprglass then
        hl.plugin.hyprglass.config({ layers = { enabled = active } })
        hl.window_rule({
            name = "caelestia-nexus-glass",
            match = { class = "org[.]quickshell", title = "Nexus — .*" },
            tag = active and "+hyprglass_enabled" or "-hyprglass_enabled",
        })
        hl.window_rule({
            name = "caelestia-nexus-glass-material",
            match = { class = "org[.]quickshell", title = "Nexus — .*" },
            tag = "+hyprglass_preset_caelestia-readable",
        })
    end
end
