#!/usr/bin/env bash
# ==============================================================================
# Menu de Energia Elegante com Wofi para Waybar
# ==============================================================================

OPCAO=$(echo -e "  Bloquear\n󰤄  Suspender\n󰑐  Reiniciar\n  Desligar\n󰗽  Sair da Sessão" \
  | wofi --dmenu \
         --hide-search \
         --hide-scroll \
         --prompt "Energia" \
         --width 240 \
         --height 250 \
         --style "$HOME/.config/waybar/wofi-power.css" 2>/dev/null \
  || echo "")

case "$OPCAO" in
  *"Bloquear"*)
    if command -v swaylock >/dev/null 2>&1; then
        swaylock -f -c 0d0d0d
    elif command -v loginctl >/dev/null 2>&1; then
        loginctl lock-session
    fi
    ;;
  *"Suspender"*)
    systemctl suspend
    ;;
  *"Reiniciar"*)
    systemctl reboot
    ;;
  *"Desligar"*)
    systemctl poweroff
    ;;
  *"Sair"*)
    if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
        hyprctl dispatch exit
    else
        loginctl terminate-session self
    fi
    ;;
esac
