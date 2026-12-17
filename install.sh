#!/usr/bin/env bash
# ==============================================================================
# Instalador Seguro — Hyprland Dynamic Waybar & Wallpaper Color Engine
# Compatível com desktops e notebooks (Intel, AMD e GPUs híbridas NVIDIA).
# Cria backup automático (.bak.<timestamp>) antes de sobrescrever configurações.
# ==============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TS="$(date +%Y%m%d_%H%M%S)"

backup_and_copy() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [ -f "$dst" ] && [ ! -L "$dst" ]; then
        cp -p "$dst" "${dst}.bak.${TS}"
    fi
    cp -p "$src" "$dst"
}

echo "==> [1/4] Instalando configurações da Waybar (~/.config/waybar)..."
for f in config.jsonc modules-shared.jsonc style.css colors-dynamic.css wofi-power.css power-menu.sh; do
    backup_and_copy "$REPO_DIR/config/waybar/$f" "$HOME/.config/waybar/$f"
done
for s in launch.sh nitro-sense.sh nitro-gpu.sh; do
    backup_and_copy "$REPO_DIR/config/waybar/scripts/$s" "$HOME/.config/waybar/scripts/$s"
    chmod +x "$HOME/.config/waybar/scripts/$s"
done
chmod +x "$HOME/.config/waybar/power-menu.sh"

echo "==> [2/4] Instalando temas dinâmicos do Rofi (~/.config/rofi)..."
for r in config.rasi colors-dynamic.rasi applauncher.rasi bluetooth.rasi wifi.rasi wifi-password.rasi; do
    backup_and_copy "$REPO_DIR/config/rofi/$r" "$HOME/.config/rofi/$r"
done

echo "==> [3/4] Instalando scripts em ~/.local/bin e paleta Hyprland..."
for b in nitro-wallpaper-sync.py bluetooth-menu.sh wifi-menu.sh; do
    backup_and_copy "$REPO_DIR/local/bin/$b" "$HOME/.local/bin/$b"
    chmod +x "$HOME/.local/bin/$b"
done
backup_and_copy "$REPO_DIR/config/hypr/colors-dynamic.lua" "$HOME/.config/hypr/colors-dynamic.lua"
if [ ! -f "$HOME/.config/hypr/hyprpaper.conf" ]; then
    cp -p "$REPO_DIR/config/hypr/hyprpaper.conf" "$HOME/.config/hypr/hyprpaper.conf"
fi

echo "==> [4/4] Configurando e ativando timer systemd (rotação a cada 10 min)..."
backup_and_copy "$REPO_DIR/config/systemd/user/nitro-wallpaper.service" "$HOME/.config/systemd/user/nitro-wallpaper.service"
backup_and_copy "$REPO_DIR/config/systemd/user/nitro-wallpaper.timer" "$HOME/.config/systemd/user/nitro-wallpaper.timer"

systemctl --user daemon-reload
systemctl --user enable --now nitro-wallpaper.timer

echo ""
echo "Instalação concluída com sucesso!"
echo "• Coloque seus wallpapers em ~/Pictures e rode: ~/.local/bin/nitro-wallpaper-sync.py --next --notify"
echo "• Veja config/hypr/hyprland-integration.lua para os atalhos e bordas dinâmicas no Hyprland."
