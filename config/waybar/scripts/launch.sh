#!/usr/bin/env bash
# ==============================================================================
# Script de Gerenciamento do Waybar (Start, Reload e Toggle)
# Atalho: Super + W (Alterna entre ocultar e mostrar a barra)
# ==============================================================================

CONFIG_FILE="$HOME/.config/waybar/config.jsonc"
STYLE_FILE="$HOME/.config/waybar/style.css"

start_waybar() {
    killall -q waybar 2>/dev/null || true
    local tries=0
    while pgrep -x "waybar" >/dev/null 2>&1 && [ "$tries" -lt 40 ]; do
        sleep 0.05
        tries=$((tries + 1))
    done
    nohup waybar -c "$CONFIG_FILE" -s "$STYLE_FILE" >/dev/null 2>&1 &
}

case "$1" in
    --start|-s|--reload|-r)
        start_waybar
        exit 0
        ;;
esac

# Comportamento Toggle (Ativa / Desativa)
if pgrep -x "waybar" >/dev/null 2>&1; then
    killall -q waybar
    while pgrep -x "waybar" >/dev/null 2>&1; do sleep 0.05; done
else
    nohup waybar -c "$CONFIG_FILE" -s "$STYLE_FILE" >/dev/null 2>&1 &
fi
