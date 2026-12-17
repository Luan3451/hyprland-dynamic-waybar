#!/usr/bin/env bash
# ==============================================================================
# Telemetria NVIDIA GeForce GTX 1050 Mobile (PCI-Runtime Safe)
# Não acorda a dGPU quando suspensa na bateria.
# ==============================================================================

GPU_PCI_STATUS="/sys/bus/pci/devices/0000:01:00.0/power/runtime_status"

if [ -r "$GPU_PCI_STATUS" ]; then
    RUNTIME=$(cat "$GPU_PCI_STATUS" 2>/dev/null)
    if [ "$RUNTIME" != "active" ]; then
        TOOLTIP="󰢮  NVIDIA GeForce GTX 1050 Mobile\\nEstado: Suspensa (${RUNTIME}) — Economia de energia ativa"
        printf '{"text":"󰢮  Idle","tooltip":"%s","class":"gpu-idle"}\n' "$TOOLTIP"
        exit 0
    fi
fi

if ! command -v nvidia-smi >/dev/null 2>&1; then
    printf '{"text":"󰢮  N/A","tooltip":"nvidia-smi não encontrado","class":"gpu-idle"}\n'
    exit 0
fi

RAW=$(nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.total,pstate --format=csv,noheader,nounits 2>/dev/null | head -n1)

if [ -z "$RAW" ]; then
    printf '{"text":"󰢮  Off","tooltip":"GTX 1050 indisponível","class":"gpu-idle"}\n'
    exit 0
fi

IFS=',' read -r TEMP UTIL MEM_USED MEM_TOTAL PSTATE <<< "$RAW"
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
TOOLTIP="󰢮  NVIDIA GeForce GTX 1050 Mobile\\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\\n Temperatura: ${TEMP}°C\\n󰓅 Uso GPU: ${UTIL}% (Estado ${PSTATE})\\n󰍛 VRAM: ${MEM_USED} MiB / ${MEM_TOTAL} MiB\\n\\n󰍽 Clique: Abrir monitor nvidia-smi"

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$TEXT" "$TOOLTIP" "$CLASS"
