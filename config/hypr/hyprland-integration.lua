-- =============================================================================
-- Trecho de Integração para ~/.config/hypr/hyprland.lua (Hyprland >= 0.57 Lua)
-- Carrega bordas dinâmicas sincronizadas com o wallpaper, autostart e atalhos.
-- =============================================================================

-- 1. Autostart (dentro de hl.on("hyprland.start", function() ... end))
hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.config/waybar/scripts/launch.sh --start")
    hl.exec_cmd("pgrep -x hyprpaper >/dev/null || hyprpaper")
    hl.exec_cmd("sleep 0.6 && " .. os.getenv("HOME") .. "/.local/bin/nitro-wallpaper-sync.py --restore")
    hl.exec_cmd("systemctl --user start nitro-wallpaper.timer")
end)

-- 2. Bordas Dinâmicas Sincronizadas com o Wallpaper Ativo
local ok_dyn, dyn_colors = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/colors-dynamic.lua")
local active_border_colors = (ok_dyn and type(dyn_colors) == "table" and dyn_colors.active)
    or { "rgba(e63946ee)", "rgba(ff5c6cee)", "rgba(8a0f1aee)" }
local inactive_border_color = (ok_dyn and type(dyn_colors) == "table" and dyn_colors.inactive)
    or "rgba(262938cc)"

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = { top = 8, right = 8, bottom = 5, left = 8 },
        border_size = 2,
        col = {
            active_border   = { colors = active_border_colors, angle = 45 },
            inactive_border = inactive_border_color,
        },
        layout = "dwindle",
    },
})

-- 3. Atalhos de Utilitários (Waybar, Troca Instantânea de Wallpaper, Wi-Fi e Bluetooth)
local mainMod = "SUPER"
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/waybar/scripts/launch.sh"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/nitro-wallpaper-sync.py --next --notify"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/wifi-menu.sh"))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/bluetooth-menu.sh"))

-- 4. Geometria Calibrada por Monitor (Tela Notebook 1.5x vs Monitor Auxiliar 1.0x)
for i = 1, 5 do
    hl.workspace_rule({
        workspace  = tostring(i),
        monitor    = "eDP-1",
        persistent = true,
        gaps_in    = 4,
        gaps_out   = { top = 10, right = 10, bottom = 6, left = 10 },
    })
end

for i = 6, 10 do
    hl.workspace_rule({
        workspace  = tostring(i),
        monitor    = "HDMI-A-1",
        persistent = true,
        gaps_in    = 4,
        gaps_out   = { top = 6, right = 8, bottom = 4, left = 8 },
    })
end
