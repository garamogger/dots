-- Acer — Hyprland Lua keybindings
-- C-j/C-k navigate, C-h/C-l back/enter inside Walker menus, Enter confirms,
-- Esc closes, arrows remain available, and mouse remains enabled.
local mainMod = "SUPER"
local home = os.getenv("HOME")
local scripts = home .. "/.local/bin"

local function exec(cmd)
    return hl.dsp.exec_cmd(cmd)
end

-------------------- Applications and Acer controls --------------------
hl.bind(mainMod .. " + Return", exec("ghostty"))
hl.bind(mainMod .. " + Y", exec("ghostty -e yazi"))
hl.bind(mainMod .. " + E", exec("emacsclient -c -n -a emacs"))
hl.bind(mainMod .. " + W", exec("zen-browser"))
hl.bind(mainMod .. " + M", exec("ghostty -e cliamp"))
hl.bind(mainMod .. " + R", exec("ghostty -e newsboat"))
hl.bind(mainMod .. " + D", exec(scripts .. "/walker-menu menus:displays"))

hl.bind("ALT_L + Space", exec(scripts .. "/walker-menu"))
hl.bind(mainMod .. " + S", exec(scripts .. "/walker-menu menus:system"))
hl.bind(mainMod .. " + SHIFT + A", exec(scripts .. "/walker-menu menus:audio"))
hl.bind(mainMod .. " + N", exec("swaync-client -t -sw"))
hl.bind(mainMod .. " + SHIFT + N", exec(scripts .. "/dnd-toggle"))
hl.bind(mainMod .. " + CTRL + N", exec("swaync-client -C -sw"))
hl.bind("CTRL + ALT + C", exec(scripts .. "/walker-menu clipboard"))
hl.bind(mainMod .. " + period", exec(scripts .. "/walker-menu symbols"))
hl.bind(mainMod .. " + SHIFT + W", exec(scripts .. "/walker-menu menus:wallpaper"))
hl.bind(mainMod .. " + P", exec(scripts .. "/walker-menu menus:power"))
hl.bind(mainMod .. " + slash", exec(scripts .. "/walker-menu menus:keybindings"))
hl.bind(mainMod .. " + ALT + L", exec("hyprlock"))
hl.bind(mainMod .. " + SHIFT + B", exec("pkill -USR1 -x waybar"))
hl.bind("Print", exec(scripts .. "/screenshot"))
hl.bind("XF86PowerOff", exec(scripts .. "/walker-menu menus:power"), { locked = true })

--------------------- Window management ---------------------
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exit())
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.reload_config())

-- Focus (vim-style + arrows)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Move windows (vim-style + arrows)
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))

-- Resize (vim-style)
hl.bind(mainMod .. " + CTRL + H", hl.dsp.window.resize({ x = -40, y = 0, relative = true }))
hl.bind(mainMod .. " + CTRL + J", hl.dsp.window.resize({ x = 0, y = 40, relative = true }))
hl.bind(mainMod .. " + CTRL + K", hl.dsp.window.resize({ x = 0, y = -40, relative = true }))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.window.resize({ x = 40, y = 0, relative = true }))

-- Layout and floating
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + V", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + T", hl.dsp.group.toggle())
hl.bind(mainMod .. " + A", hl.dsp.group.next())

-------------------- SwayNC Vim navigation --------------------
-- SwayNC is a GTK layer surface with fixed keybindings; bridge C-j/k/h/l
-- through a Hyprland submap while its control center is open.
local function sc_send(key)
    return hl.dsp.send_shortcut({ mods = "", key = key })
end

hl.define_submap("swaync", function()
    hl.bind("CTRL + j", sc_send("Down"))
    hl.bind("CTRL + k", sc_send("Up"))
    hl.bind("CTRL + l", sc_send("Return"))
    hl.bind("CTRL + h", sc_send("Escape"))
    hl.bind("Return", sc_send("Return"))
    hl.bind("Escape", sc_send("Escape"))
end)

hl.on("layer.opened", function(ls)
    if ls and ls.namespace == "swaync-control-center" then
        hl.dispatch(hl.dsp.submap("swaync"))
    end
end)

hl.on("layer.closed", function(ls)
    if ls and ls.namespace == "swaync-control-center" then
        hl.dispatch(hl.dsp.submap("reset"))
    end
end)

--------------------- Workspaces ---------------------
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + minus", hl.dsp.focus({ workspace = 11 }))
hl.bind(mainMod .. " + equal", hl.dsp.focus({ workspace = 12 }))
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = 11 }))
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.window.move({ workspace = 12 }))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

--------------------- Mouse bindings ---------------------
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

--------------------- Multimedia keys ---------------------
hl.bind("XF86AudioRaiseVolume", exec("swayosd-client --output-volume raise"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", exec("swayosd-client --output-volume lower"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", exec("swayosd-client --output-volume mute-toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", exec("swayosd-client --input-volume mute-toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", exec(scripts .. "/swayosd-brightness raise"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", exec(scripts .. "/swayosd-brightness lower"), { locked = true, repeating = true })
hl.bind("XF86AudioNext", exec("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", exec("playerctl previous"), { locked = true })
