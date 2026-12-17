#!/usr/bin/env bash
# ==============================================================================
# HUD Telemetry & Power Profile Switcher (Intel & AMD CPUs + Hybrid GPUs)
# Auto-detects CPU hwmon sensor, machine model, and PCI runtime GPU state.
# ==============================================================================

find_nvidia_pci() {
    for dev in /sys/bus/pci/devices/*; do
        if [ -r "$dev/vendor" ] && [ -r "$dev/class" ]; then
            vendor=$(cat "$dev/vendor" 2>/dev/null)
            class=$(cat "$dev/class" 2>/dev/null)
            case "$class" in
                0x0300*|0x0302*)
                    if [ "$vendor" = "0x10de" ]; then
                        echo "$dev"
                        return 0
                    fi
                    ;;
            esac
        fi
    done
    return 1
}

get_cpu_temp() {
    local raw=""
    # Suporte universal: Intel (coretemp) e AMD Ryzen (k10temp / zenpower)
    for h in /sys/class/hwmon/hwmon*; do
        [ -r "$h/name" ] || continue
        name=$(cat "$h/name" 2>/dev/null)
        case "$name" in
            coretemp|k10temp|zenpower|cpu_thermal|thinkpad)
                if [ -r "$h/temp1_input" ]; then
                    raw=$(cat "$h/temp1_input" 2>/dev/null)
                    break
                fi
                ;;
        esac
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

get_cpu_name() {
    awk -F': ' '/model name/ {gsub(/\(R\)|\(TM\)|CPU|Processor/, "", $2); gsub(/  +/, " ", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null | cut -c1-28
}

get_machine_name() {
    if [ -r /sys/devices/virtual/dmi/id/product_name ]; then
        cat /sys/devices/virtual/dmi/id/product_name 2>/dev/null | tr -d '\n'
    else
        hostname 2>/dev/null || echo "Linux Desktop"
    fi
}

get_profile() {
    if command -v powerprofilesctl >/dev/null 2>&1; then
        powerprofilesctl get 2>/dev/null || echo "balanced"
    elif [ -r /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ]; then
        gov=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)
        case "$gov" in
            performance) echo "performance" ;;
            powersave)   echo "power-saver" ;;
            *)           echo "balanced" ;;
        esac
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
            LABEL="Performance"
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
            -h string:x-canonical-private-synchronous:power-profile \
            "Perfil de Energia" "Modo ativo: ${LABEL}" 2>/dev/null || true
    fi
    exit 0
fi

PROFILE=$(get_profile)
CPU_TEMP=$(get_cpu_temp)
MACHINE=$(get_machine_name)
CPU_MODEL=$(get_cpu_name)

GPU_STATE="Integrada"
NV_PCI=$(find_nvidia_pci || true)
if [ -n "$NV_PCI" ] && [ -r "$NV_PCI/power/runtime_status" ]; then
    PCI_RUNTIME=$(cat "$NV_PCI/power/runtime_status" 2>/dev/null)
    if [ "$PCI_RUNTIME" = "active" ] && command -v nvidia-smi >/dev/null 2>&1; then
        GPU_INFO=$(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,pstate --format=csv,noheader,nounits 2>/dev/null | head -n1)
        if [ -n "$GPU_INFO" ]; then
            IFS=',' read -r G_TEMP G_UTIL G_PSTATE <<< "$GPU_INFO"
            GPU_STATE="${G_TEMP// /}°C (${G_UTIL// /}% · ${G_PSTATE// /})"
        else
            GPU_STATE="NVIDIA Ativa"
        fi
    else
        GPU_STATE="Idle (Suspensa p/ bateria)"
    fi
else
    for busy in /sys/class/drm/card*/device/gpu_busy_percent; do
        if [ -r "$busy" ]; then
            G_UTIL=$(cat "$busy" 2>/dev/null)
            GPU_STATE="${G_UTIL}% em uso"
            break
        fi
    done
fi

case "$PROFILE" in
    performance)
        ICON="󰈸"
        MODE_NAME="Performance"
        TEXT="${ICON} TURBO ${CPU_TEMP}°C"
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

TOOLTIP="󰓅  ${MACHINE} — Telemetria\\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\\n⚡ Perfil: ${MODE_NAME}\\n  CPU (${CPU_MODEL}): ${CPU_TEMP}°C\\n󰢮  GPU: ${GPU_STATE}\\n\\n󰍽 Clique: Alternar Perfil (Eco ▸ Equilibrado ▸ Turbo)\\n󰍽 Hover: Expandir GPU / CPU / RAM"

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$TEXT" "$TOOLTIP" "$CSS_CLASS"
