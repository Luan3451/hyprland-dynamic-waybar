#!/usr/bin/env bash
# ==============================================================================
# NitroSense HUD — Perfil de Energia + Telemetria Térmica (Acer Nitro AN515-51)
# ==============================================================================

GPU_PCI_STATUS="/sys/bus/pci/devices/0000:01:00.0/power/runtime_status"

get_cpu_temp() {
    local raw=""
    for f in /sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input; do
        if [ -r "$f" ]; then
            raw=$(cat "$f" 2>/dev/null)
            break
        fi
    done
    if [ -z "$raw" ] && [ -r /sys/class/thermal/thermal_zone0/temp ]; then
        raw=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
    fi
    if [ -n "$raw" ]; then
        echo $(( raw / 1000 ))
    else
        echo "0"
    fi
}

get_profile() {
    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl get 2>/dev/null || echo "balanced"
    else
        echo "balanced"
    fi
}

if [ "$1" = "--toggle" ]; then
    CURRENT=$(get_profile)
    case "$CURRENT" in
        power-saver)
            NEXT="balanced"
            LABEL="Equilibrado"
            ;;
        balanced)
            NEXT="performance"
            LABEL="Nitro Performance"
            ;;
        *)
            NEXT="power-saver"
            LABEL="Eco / Economia"
            ;;
    esac

    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl set "$NEXT" 2>/dev/null
    fi
    pkill -RTMIN+8 waybar 2>/dev/null || true

    if command -v notify-send >/dev/null 2>&1; then
        notify-send -u low -t 2200 \
            -h string:x-canonical-private-synchronous:nitro-profile \
            "Acer NitroSense" "Modo de energia: ${LABEL}" 2>/dev/null || true
    fi
    exit 0
fi

PROFILE=$(get_profile)
CPU_TEMP=$(get_cpu_temp)

GPU_STATE="Indisponível"
if [ -r "$GPU_PCI_STATUS" ]; then
    PCI_RUNTIME=$(cat "$GPU_PCI_STATUS" 2>/dev/null)
    if [ "$PCI_RUNTIME" = "active" ] && command -v nvidia-smi >/dev/null 2>&1; then
        GPU_INFO=$(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,pstate --format=csv,noheader,nounits 2>/dev/null | head -n1)
        if [ -n "$GPU_INFO" ]; then
            IFS=',' read -r G_TEMP G_UTIL G_PSTATE <<< "$GPU_INFO"
            G_TEMP="${G_TEMP// /}"
            G_UTIL="${G_UTIL// /}"
            G_PSTATE="${G_PSTATE// /}"
            GPU_STATE="${G_TEMP}°C (${G_UTIL}% · ${G_PSTATE})"
        else
            GPU_STATE="Ativa"
        fi
    else
        GPU_STATE="Idle (Suspensa p/ bateria)"
    fi
fi

case "$PROFILE" in
    performance)
        ICON="󰈸"
        MODE_NAME="Nitro Performance"
        TEXT="${ICON} NITRO ${CPU_TEMP}°C"
        BASE_CLASS="perf"
        ;;
    power-saver)
        ICON="󰌪"
        MODE_NAME="Eco / Bateria"
        TEXT="${ICON}  ${CPU_TEMP}°C"
        BASE_CLASS="eco"
        ;;
    *)
        ICON="󰓅"
        MODE_NAME="Equilibrado"
        TEXT="${ICON}  ${CPU_TEMP}°C"
        BASE_CLASS="bal"
        ;;
esac

if [ "$CPU_TEMP" -ge 85 ]; then
    CSS_CLASS="hot"
elif [ "$CPU_TEMP" -ge 75 ] && [ "$BASE_CLASS" != "perf" ]; then
    CSS_CLASS="warm"
else
    CSS_CLASS="$BASE_CLASS"
fi

TOOLTIP="󰓅  Acer Nitro 5 (AN515-51) — NitroSense\\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\\n⚡ Perfil: ${MODE_NAME}\\n  CPU (i7-7700HQ): ${CPU_TEMP}°C\\n󰢮  GPU (GTX 1050): ${GPU_STATE}\\n\\n󰍽 Clique: Alternar Perfil (Eco ▸ Equilibrado ▸ Nitro)\\n󰍽 Hover: Expandir CPU / RAM / GTX 1050"

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$TEXT" "$TOOLTIP" "$CSS_CLASS"
