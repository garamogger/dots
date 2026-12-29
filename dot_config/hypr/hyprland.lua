-- Acer — Hyprland Lua configuration
-- Catppuccin Mocha base + Matugen accent colors.
local home = os.getenv("HOME")
local scripts = home .. "/.local/bin"
local colors_file = home .. "/.cache/matugen/hyprland_colors.lua"

local ok, colors = pcall(dofile, colors_file)
if not ok or type(colors) ~= "table" then
    colors = {
        base = "1e1e2e",
        mantle = "181825",
        crust = "11111b",
        surface0 = "313244",
        surface1 = "45475a",
        surface2 = "585b70",
        overlay0 = "6c7086",
        text = "cdd6f4",
        subtext0 = "a6adc8",
        accent = "cba6f7",
        accent2 = "89b4fa",
        accent3 = "f5c2e7",
    }
end

local function rgba(hex, alpha)
    alpha = alpha or "ee"
    return "rgba(" .. hex .. alpha .. ")"
end

-----------------------
---- MONITORS --------
-----------------------
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1,
})

-----------------------
---- AUTOSTART --------
-----------------------
hl.on("hyprland.start", function()
    hl.exec_cmd(scripts .. "/session-services-start")
    hl.exec_cmd(scripts .. "/session-init")
    hl.exec_cmd(scripts .. "/wallpaper-set restore")
    hl.exec_cmd(scripts .. "/elephant-start")
    hl.exec_cmd(scripts .. "/walker-service")
    hl.exec_cmd(scripts .. "/swayosd-start")
    hl.exec_cmd("emacs --daemon")
end)

-------------------------------
---- ENVIRONMENT --------------
-------------------------------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GTK_IM_MODULE", "simple")
hl.env("TZ", "America/Sao_Paulo")

-----------------------
---- LOOK AND FEEL ----
-----------------------
hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 8,
        border_size = 1,
        col = {
            active_border = {
                colors = { rgba(colors.accent), rgba(colors.accent2) },
                angle = 45,
            },
            inactive_border = rgba(colors.surface1, "cc"),
        },
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },

    decoration = {
        rounding = 10,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.95,

        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = rgba(colors.crust, "ee"),
        },

        blur = {
            enabled = false,
            size = 3,
            passes = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 }       } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 3,    bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 2.5,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 2.2,  bezier = "easeOutQuint", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.1,  bezier = "quick", style = "popin 90%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.0,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.0,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 1.5,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 2.0,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 2.0,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.0,  bezier = "quick", style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.2,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.0,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 2.5,  bezier = "quick", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 2.5,  bezier = "quick", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 2.5,  bezier = "quick", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 3,    bezier = "quick" })

hl.config({
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
})

---------------
---- INPUT ----
---------------
hl.config({
    input = {
        kb_layout = "br",
        kb_variant = "abnt2",
        kb_model = "abnt2",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        repeat_rate = 50,
        repeat_delay = 200,
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})

-------------------
---- KEYBINDINGS ---
-------------------
require("./bindings")

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})
