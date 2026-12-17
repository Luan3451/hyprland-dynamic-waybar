#!/usr/bin/env bash
# ==============================================================================
# Gerenciador Visual Simples de Bluetooth para Hyprland / Waybar
# Estilo: Acer Nitro Obsidian & Crimson (Rofi + fallback Blueman)
# ==============================================================================

THEME_FILE="$HOME/.config/rofi/bluetooth.rasi"

# Se o Rofi já estiver aberto neste menu, fecha ao clicar novamente (toggle)
if pgrep -f "rofi.*bluetooth.rasi" >/dev/null 2>&1; then
    pkill -f "rofi.*bluetooth.rasi"
    exit 0
fi

run_menu() {
    local prompt="$1"
    if command -v rofi >/dev/null 2>&1; then
        rofi -no-config -theme "$THEME_FILE" -dmenu -i -p "$prompt"
    elif command -v wofi >/dev/null 2>&1; then
        wofi --dmenu --prompt "$prompt" --width 500 --height 420 --cache-file /dev/null --hide-scroll --insensitive
    fi
}

notify() {
    local title="$1"
    local msg="$2"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "Bluetooth" -u low -t 2800 \
            -h string:x-canonical-private-synchronous:bt-menu \
            "$title" "$msg" 2>/dev/null || true
    fi
}

get_device_icon() {
    local info="$1"
    local icon_type
    icon_type=$(printf '%s\n' "$info" | awk -F': ' '/Icon:/ {print $2; exit}')
    case "$icon_type" in
        *headset*|*headphone*|*audio*) echo "" ;;
        *keyboard*)                    echo "󰌌" ;;
        *mouse*)                       echo "󰍽" ;;
        *gaming*|*input-gaming*)       echo "󰖺" ;;
        *phone*)                       echo "" ;;
        *watch*)                       echo "󰖉" ;;
        *)                             echo "" ;;
    esac
}

is_powered() {
    bluetoothctl show 2>/dev/null | grep -q "Powered: yes"
}

manage_device_submenu() {
    local mac="$1"
    local name="$2"
    local connected="$3"

    local opts=""
    if [ "$connected" = "yes" ]; then
        opts+="󰂲  Desconectar de ${name}\n"
        opts+="󰑐  Reconectar ${name}\n"
    else
        opts+="󰂱  Conectar a ${name}\n"
    fi
    opts+="󰆴  Esquecer / Remover pareamento\n"
    opts+="  Voltar ao menu principal"

    local sub
    sub=$(printf '%b' "$opts" | run_menu "$name")
    [ -z "$sub" ] && exit 0

    case "$sub" in
        *"Conectar a"*)
            notify "Bluetooth" "Conectando a ${name}..."
            if bluetoothctl connect "$mac" >/dev/null 2>&1; then
                notify "Bluetooth" "Conectado a ${name}!"
            else
                notify "Bluetooth" "Não foi possível conectar a ${name}. Verifique se está ligado."
            fi
            ;;
        *"Desconectar de"*)
            bluetoothctl disconnect "$mac" >/dev/null 2>&1
            notify "Bluetooth" "${name} desconectado."
            ;;
        *"Reconectar"*)
            notify "Bluetooth" "Reconectando ${name}..."
            bluetoothctl disconnect "$mac" >/dev/null 2>&1
            sleep 1
            if bluetoothctl connect "$mac" >/dev/null 2>&1; then
                notify "Bluetooth" "${name} reconectado!"
            else
                notify "Bluetooth" "Falha ao reconectar ${name}."
            fi
            ;;
        *"Esquecer"*)
            bluetoothctl remove "$mac" >/dev/null 2>&1
            notify "Bluetooth" "${name} foi removido dos dispositivos salvos."
            ;;
        *"Voltar"*)
            exec "$0"
            ;;
    esac
}

scan_and_pair_menu() {
    notify "Bluetooth" "Procurando novos dispositivos próximos (5s)..."
    bluetoothctl --timeout 5 scan on >/dev/null 2>&1
    bluetoothctl scan off >/dev/null 2>&1 || true

    local paired_macs
    paired_macs=$(bluetoothctl devices Paired </dev/null 2>/dev/null | grep -E '^Device ([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2} ' | awk '{print $2}')

    local scan_list=""
    while read -r _ mac name; do
        [ -z "$mac" ] && continue
        # Ignorar já pareados
        if printf '%s\n' "$paired_macs" | grep -q "^${mac}$"; then
            continue
        fi
        # Ignorar endereços MAC anônimos sem nome real (ex: 30-D4-91-64-FA-A6)
        if printf '%s' "$name" | grep -Eq '^([0-9A-Fa-f]{2}[-:]){5}[0-9A-Fa-f]{2}$'; then
            continue
        fi
        scan_list+="  ${name}  [${mac}]\n"
    done < <(bluetoothctl devices </dev/null 2>/dev/null | grep -E '^Device ([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2} ')

    if [ -z "$scan_list" ]; then
        notify "Bluetooth" "Nenhum dispositivo novo com nome encontrado. Coloque o aparelho em modo pareamento."
        exec "$0"
    fi

    scan_list+="──────────────────────────────────────────────\n"
    scan_list+="  Parear com PIN / Janela Completa (Blueman)\n"
    scan_list+="  Voltar"

    local pick
    pick=$(printf '%b' "$scan_list" | run_menu "Novos Dispositivos")
    [ -z "$pick" ] && exit 0

    case "$pick" in
        *"Voltar"*)
            exec "$0"
            ;;
        *"Blueman"*)
            nohup blueman-manager >/dev/null 2>&1 &
            exit 0
            ;;
        *"["*"]"*)
            local target_mac target_name
            target_mac=$(printf '%s' "$pick" | sed -n 's/.*\[\([0-9A-Fa-f:]*\)\].*/\1/p')
            target_name=$(printf '%s' "$pick" | sed -E 's/^[^ ]+  (.*)  \[[0-9A-Fa-f:]+\]$/\1/')
            if [ -n "$target_mac" ]; then
                notify "Bluetooth" "Pareando e conectando a ${target_name}..."
                bluetoothctl trust "$target_mac" >/dev/null 2>&1
                bluetoothctl pair "$target_mac" >/dev/null 2>&1 || true
                if bluetoothctl connect "$target_mac" >/dev/null 2>&1; then
                    notify "Bluetooth" "${target_name} conectado com sucesso!"
                else
                    notify "Bluetooth" "Se o dispositivo exigir PIN na tela, use a opção Janela Completa (Blueman)."
                fi
            fi
            ;;
    esac
}

# ==============================================================================
# Menu Principal
# ==============================================================================

# Garantir que um scan antigo não fique travado drenando energia
bluetoothctl scan off >/dev/null 2>&1 || true

MENU=""

if ! is_powered; then
    MENU+="󰂲  Bluetooth: DESLIGADO (Clique para Ligar)\n"
    MENU+="  Abrir Janela Gráfica (Blueman)"
else
    MENU+="󰂯  Bluetooth: LIGADO (Clique para Desligar)\n"
    MENU+="󰍉  Procurar Novos Dispositivos (Parear)\n"
    MENU+="  Abrir Janela Gráfica (Blueman)\n"
    MENU+="──────────────────────────────────────────────\n"

    PAIRED_LINES=""
    while read -r _ mac name; do
        [ -z "$mac" ] && continue
        info=$(bluetoothctl info "$mac" </dev/null 2>/dev/null)
        icon=$(get_device_icon "$info")
        if printf '%s\n' "$info" | grep -q "Connected: yes"; then
            batt=$(printf '%s\n' "$info" | sed -n 's/.*Battery Percentage:.*(\([0-9]*\)).*/\1/p')
            if [ -n "$batt" ]; then
                PAIRED_LINES+="${icon}  ${name}  (Conectado • ${batt}% 🔋)  [${mac}]\n"
            else
                PAIRED_LINES+="${icon}  ${name}  (Conectado)  [${mac}]\n"
            fi
        else
            PAIRED_LINES+="${icon}  ${name}  (Salvo • Clique p/ Conectar)  [${mac}]\n"
        fi
    done < <(bluetoothctl devices Paired </dev/null 2>/dev/null | grep -E '^Device ([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2} ')

    if [ -n "$PAIRED_LINES" ]; then
        MENU+="$PAIRED_LINES"
    else
        MENU+="  Nenhum dispositivo salvo ainda (use Procurar acima)"
    fi
fi

CHOICE=$(printf '%b' "$MENU" | run_menu "Bluetooth")
[ -z "$CHOICE" ] && exit 0

case "$CHOICE" in
    *"Bluetooth: DESLIGADO"*)
        rfkill unblock bluetooth 2>/dev/null || true
        bluetoothctl power on >/dev/null 2>&1
        notify "Bluetooth" "Bluetooth ativado."
        exec "$0"
        ;;
    *"Bluetooth: LIGADO"*)
        bluetoothctl power off >/dev/null 2>&1
        notify "Bluetooth" "Bluetooth desligado."
        ;;
    *"Procurar Novos Dispositivos"*)
        scan_and_pair_menu
        ;;
    *"Blueman"*)
        nohup blueman-manager >/dev/null 2>&1 &
        ;;
    *"["*"]"*)
        DEV_MAC=$(printf '%s' "$CHOICE" | sed -n 's/.*\[\([0-9A-Fa-f:]*\)\].*/\1/p')
        DEV_NAME=$(printf '%s' "$CHOICE" | sed -E 's/^[^ ]+  ([^()]+)  \(.*$/\1/' | sed 's/ *$//')
        if [ -n "$DEV_MAC" ]; then
            if printf '%s' "$CHOICE" | grep -q "(Conectado"; then
                manage_device_submenu "$DEV_MAC" "$DEV_NAME" "yes"
            else
                # 1 clique conecta direto; se quiser opções, caso falhe ou conecte avisa na hora!
                notify "Bluetooth" "Conectando a ${DEV_NAME}..."
                if bluetoothctl connect "$DEV_MAC" >/dev/null 2>&1; then
                    notify "Bluetooth" "Conectado a ${DEV_NAME}!"
                else
                    manage_device_submenu "$DEV_MAC" "$DEV_NAME" "no"
                fi
            fi
        fi
        ;;
esac
