#!/usr/bin/env bash
# ==============================================================================
# Telemetria Universal de GPU (NVIDIA PCI-Runtime Safe + AMD Radeon + Intel)
# Não acorda GPUs dedicadas NVIDIA quando suspensas na bateria.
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

NV_DEV=$(find_nvidia_pci || true)

if [ -n "$NV_DEV" ]; then
    if [ -r "$NV_DEV/power/runtime_status" ]; then
        RUNTIME=$(cat "$NV_DEV/power/runtime_status" 2>/dev/null)
        if [ "$RUNTIME" != "active" ]; then
            TOOLTIP="󰢮  GPU NVIDIA Dedicada\\nEstado: Suspensa (${RUNTIME}) — Economia de bateria ativa"
            printf '{"text":"󰢮  Idle","tooltip":"%s","class":"gpu-idle"}\n' "$TOOLTIP"
            exit 0
        fi
    fi

    if command -v nvidia-smi >/dev/null 2>&1; then
        RAW=$(nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total,pstate --format=csv,noheader,nounits 2>/dev/null | head -n1)
        if [ -n "$RAW" ]; then
            IFS=',' read -r GNAME TEMP UTIL MEM_USED MEM_TOTAL PSTATE <<< "$RAW"
            TEMP="${TEMP// /}"
            UTIL="${UTIL// /}"
            MEM_USED="${MEM_USED// /}"
            MEM_TOTAL="${MEM_TOTAL// /}"
            PSTATE="${PSTATE// /}"

            if [ "${TEMP:-0}" -ge 80 ]; then
                CLASS="gpu-hot"
            elif [ "${UTIL:-0}" -ge 35 ]; then
                CLASS="gpu-busy"
            else
                CLASS="gpu-active"
            fi

            TEXT="󰢮  ${TEMP}°C · ${UTIL}%"
            TOOLTIP="󰢮 ${GNAME}\\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\\n Temperatura: ${TEMP}°C\\n󰓅 Uso GPU: ${UTIL}% (Estado ${PSTATE})\\n󰍛 VRAM: ${MEM_USED} MiB / ${MEM_TOTAL} MiB"
            printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$TEXT" "$TOOLTIP" "$CLASS"
            exit 0
        fi
    fi
fi

# Fallback automático para AMD Radeon / Intel (via sysfs DRM)
for card in /sys/class/drm/card[0-9]; do
    if [ -r "$card/device/gpu_busy_percent" ]; then
        UTIL=$(cat "$card/device/gpu_busy_percent" 2>/dev/null || echo "0")
        TEMP=""
        for t in "$card"/device/hwmon/hwmon*/temp1_input; do
            if [ -r "$t" ]; then
                RAW_T=$(cat "$t" 2>/dev/null)
                [ -n "$RAW_T" ] && TEMP="$(( RAW_T / 1000 ))°C · "
                break
            fi
        done
        CLASS="gpu-active"
        [ "${UTIL:-0}" -ge 40 ] && CLASS="gpu-busy"
        printf '{"text":"󰢮  %s%s%%","tooltip":"󰢮 GPU Integrada / Radeon\\nUso: %s%%","class":"%s"}\n' "$TEMP" "$UTIL" "$UTIL" "$CLASS"
        exit 0
    fi
done

printf '{"text":"󰢮  GPU","tooltip":"Telemetria GPU indisponível","class":"gpu-idle"}\n'
