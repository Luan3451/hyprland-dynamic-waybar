#!/usr/bin/env bash
# ==============================================================================
# Gerenciador Visual de Wi-Fi e Modo Avião para Hyprland / Waybar
# Integração: Rofi (estilizado em Tokyo Night / Dracula Carmesim)
# ==============================================================================

# Seletor Principal via Rofi
run_menu() {
    local prompt="$1"
    local theme_file="$HOME/.config/rofi/wifi.rasi"

    if command -v rofi >/dev/null 2>&1; then
        rofi -no-config -theme "$theme_file" -dmenu -i -p "$prompt"
    elif command -v wofi >/dev/null 2>&1; then
        wofi --dmenu --prompt "$prompt" --width 450 --height 500 --cache-file /dev/null --hide-scroll --insensitive
    fi
}

# Prompt de Senha via Rofi
run_password() {
    local prompt="$1"
    local theme_file="$HOME/.config/rofi/wifi-password.rasi"

    if command -v rofi >/dev/null 2>&1; then
        rofi -no-config -theme "$theme_file" -dmenu -password -i -p "$prompt"
    elif command -v wofi >/dev/null 2>&1; then
        wofi --dmenu --password --prompt "$prompt" --width 380 --height 150 --cache-file /dev/null
    fi
}

notify() {
    local title="$1"
    local message="$2"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "Wi-Fi" -i network-wireless "$title" "$message"
    fi
}

# ==============================================================================
# 1. Obter Status do Sistema
# ==============================================================================

# Interface Wi-Fi ativa
WIFI_DEV=$(nmcli -t -f DEVICE,TYPE dev 2>/dev/null | grep ':wifi$' | cut -d: -f1 | head -n 1)
[ -z "$WIFI_DEV" ] && WIFI_DEV="wlp2s0"

# Status de Wi-Fi e Rede
WIFI_STATE=$(nmcli -fields WIFI g 2>/dev/null | tail -n 1 | tr -d '[:space:]')
CURRENT_SSID=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2- | head -n 1)

# Status do Modo Avião (se rádio wifi ou bluetooth estiverem bloqueados por rfkill)
if rfkill list wifi 2>/dev/null | grep -q "Soft blocked: yes" && rfkill list bluetooth 2>/dev/null | grep -q "Soft blocked: yes"; then
    AIRPLANE_STATE="enabled"
    AIRPLANE_OPT="󰀝  Modo Avião: ATIVADO (Clique para Desativar)"
else
    AIRPLANE_STATE="disabled"
    AIRPLANE_OPT="󰀝  Modo Avião: DESATIVADO (Clique para Ativar)"
fi

# Status do botão Wi-Fi
if [ "$WIFI_STATE" = "enabled" ]; then
    WIFI_TOGGLE_OPT="󰖩  Wi-Fi: LIGADO (Clique para Desligar)"
else
    WIFI_TOGGLE_OPT="󰖪  Wi-Fi: DESLIGADO (Clique para Ligar)"
fi

# ==============================================================================
# 2. Construir Opções de Ação e Lista de Redes
# ==============================================================================

MENU_OPTIONS=""

if [ "$WIFI_STATE" = "disabled" ] || [ "$AIRPLANE_STATE" = "enabled" ]; then
    MENU_OPTIONS+="${AIRPLANE_OPT}\n"
    MENU_OPTIONS+="${WIFI_TOGGLE_OPT}\n"
    MENU_OPTIONS+="  Configurações Avançadas (NetworkManager)\n"
else
    MENU_OPTIONS+="${WIFI_TOGGLE_OPT}\n"
    MENU_OPTIONS+="${AIRPLANE_OPT}\n"

    # Opção direta de desconectar se estiver conectado
    if [ -n "$CURRENT_SSID" ]; then
        MENU_OPTIONS+="󰖪  Desconectar de '${CURRENT_SSID}'\n"
    fi

    MENU_OPTIONS+="󰑐  Escanear Redes (Atualizar Lista)\n"
    MENU_OPTIONS+="  Configurações Avançadas (NetworkManager)\n"
    MENU_OPTIONS+="──────────────────────────────────────────────\n"

    # Obter lista de redes Wi-Fi com banda (5GHz / 2.4GHz)
    WIFI_LIST=$(nmcli -m multiline -f IN-USE,BSSID,SSID,SIGNAL,SECURITY,FREQ device wifi list 2>/dev/null | awk '
    BEGIN { FS = ": *" }
    /^IN-USE:/   { in_use = $2 }
    /^BSSID:/    { sub(/^BSSID: */, ""); bssid = $0 }
    /^SSID:/     { sub(/^SSID: */, ""); ssid = $0 }
    /^SIGNAL:/   { signal = $2 + 0 }
    /^SECURITY:/ { sub(/^SECURITY: */, ""); sec = $0 }
    /^FREQ:/ {
        freq = $2
        if (ssid != "" && ssid != "--") {
            band = (freq ~ /^5/) ? "5 GHz" : "2.4 GHz"
            
            if (signal >= 75) icon = "󰤨"
            else if (signal >= 50) icon = "󰤥"
            else if (signal >= 25) icon = "󰤢"
            else icon = "󰤟"
            
            lock = (sec != "" && sec != "--") ? "󰌾" : "󱚵 Aberta"
            
            # Formatação alinhada
            if (in_use == "*") {
                printf "%s  %-22s [%s]  (Conectado • %2d%%)  %s\n", icon, ssid, band, signal, lock
            } else {
                printf "%s  %-22s [%s]  (%2d%%)  %s\n", icon, ssid, band, signal, lock
            }
        }
        in_use = ""; bssid = ""; ssid = ""; signal = 0; sec = ""; freq = ""
    }')

    MENU_OPTIONS+="$WIFI_LIST"
fi

# ==============================================================================
# 3. Exibir Menu e Tratar Seleção
# ==============================================================================

CHOSEN=$(echo -e "$MENU_OPTIONS" | run_menu "Rede Wi-Fi")

# Se o usuário cancelou (ESC ou clicou fora)
[ -z "$CHOSEN" ] && exit 0

case "$CHOSEN" in
    *"Modo Avião: DESATIVADO"*)
        rfkill block all 2>/dev/null || nmcli radio all off
        notify "Modo Avião" "Modo Avião Ativado. Wi-Fi e Bluetooth foram desligados."
        ;;
    *"Modo Avião: ATIVADO"*)
        rfkill unblock all 2>/dev/null
        nmcli radio all on 2>/dev/null
        nmcli radio wifi on 2>/dev/null
        notify "Modo Avião" "Modo Avião Desativado. Conexões sem fio liberadas."
        ;;
    *"Wi-Fi: LIGADO"*)
        nmcli radio wifi off
        notify "Wi-Fi" "Rádio Wi-Fi desativado."
        ;;
    *"Wi-Fi: DESLIGADO"*)
        rfkill unblock wifi 2>/dev/null
        nmcli radio wifi on
        notify "Wi-Fi" "Rádio Wi-Fi ativado."
        ;;
    *"Desconectar de"*)
        if [ -n "$CURRENT_SSID" ]; then
            nmcli device disconnect "$WIFI_DEV" 2>/dev/null || nmcli connection down id "$CURRENT_SSID" 2>/dev/null
            notify "Wi-Fi" "Desconectado da rede '${CURRENT_SSID}' com sucesso."
        fi
        ;;
    *"Escanear Redes"*)
        notify "Wi-Fi" "Escaneando redes disponíveis..."
        nmcli device wifi rescan 2>/dev/null
        sleep 1
        exec "$0"
        ;;
    *"Configurações Avançadas"*)
        nm-connection-editor &
        ;;
    *"─────"*)
        exit 0
        ;;
    *)
        # Extrair o SSID selecionado (entre os ícones e o '[5 GHz]' ou '[2.4 GHz]')
        TARGET_SSID=$(echo "$CHOSEN" | sed -E 's/^[󰤨󰤥󰤢󰤟] +//; s/ +\[(5|2\.4) GHz\].*//; s/[[:space:]]+$//')

        if [ -z "$TARGET_SSID" ]; then
            exit 0
        fi

        # Se já estiver conectado a esta rede
        if [ "$TARGET_SSID" = "$CURRENT_SSID" ]; then
            notify "Wi-Fi" "Você já está conectado a '${TARGET_SSID}'."
            exit 0
        fi

        # Verificar se já existe perfil salvo pelo SSID real (evita duplicatas 'SSID 1', 'SSID 2')
        SAVED_CON=""
        while IFS=: read -r cname ctype; do
            if [ "$ctype" = "802-11-wireless" ]; then
                cssid=$(nmcli -g 802-11-wireless.ssid connection show "$cname" 2>/dev/null || true)
                if [ "$cssid" = "$TARGET_SSID" ]; then
                    SAVED_CON="$cname"
                    break
                fi
            fi
        done < <(nmcli -t -f NAME,TYPE connection show)

        if [ -n "$SAVED_CON" ]; then
            notify "Wi-Fi" "Conectando à rede salva '${SAVED_CON}'..."
            if nmcli connection up id "$SAVED_CON"; then
                notify "Wi-Fi" "Conectado com sucesso a '${TARGET_SSID}'! 📶"
            else
                notify "Erro Wi-Fi" "Falha ao conectar em '${TARGET_SSID}' (sem criar perfil duplicado)."
            fi
        else
            # Rede nova: verificar se tem proteção por senha
            IS_SECURE=$(echo "$CHOSEN" | grep "󰌾" || true)

            if [ -n "$IS_SECURE" ]; then
                PASSWORD=$(run_password "Senha para '${TARGET_SSID}':")
                [ -z "$PASSWORD" ] && exit 0

                notify "Wi-Fi" "Autenticando em '${TARGET_SSID}'..."
                if nmcli device wifi connect "$TARGET_SSID" name "$TARGET_SSID" password "$PASSWORD"; then
                    nmcli connection modify id "$TARGET_SSID" 802-11-wireless-security.psk-flags 0 2>/dev/null || true
                    notify "Wi-Fi" "Conectado com sucesso a '${TARGET_SSID}'! 📶"
                else
                    notify "Erro Wi-Fi" "Senha incorreta ou falha na autenticação com '${TARGET_SSID}'."
                fi
            else
                notify "Wi-Fi" "Conectando à rede aberta '${TARGET_SSID}'..."
                if nmcli dev wifi connect "$TARGET_SSID" name "$TARGET_SSID"; then
                    notify "Wi-Fi" "Conectado a '${TARGET_SSID}'! 📶"
                else
                    notify "Erro Wi-Fi" "Falha ao conectar a '${TARGET_SSID}'."
                fi
            fi
        fi
        ;;
esac
