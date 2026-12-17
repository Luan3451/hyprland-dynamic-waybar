# Acer Nitro Hyprland Waybar & Dynamic Wallpaper Engine

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland_Lua-58E1FF?style=flat-square&logo=hyprland&logoColor=black)
![Waybar](https://img.shields.io/badge/Waybar_v0.16+-292A37?style=flat-square)
![Python](https://img.shields.io/badge/Python_3_%2B_Pillow-3776AB?style=flat-square&logo=python&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-e63946?style=flat-square)

Personalização completa e modular de **Waybar** (*Nitro HUD Capsule*) + **Motor Dinâmico de Wallpapers e Paleta de Cores** projetada para **Arch Linux + Hyprland** em notebooks híbridos **Acer Nitro 5** (`Intel + NVIDIA dGPU`) com suporte calibrado a múltiplos monitores.

---

## Destaques da Arquitetura

### 1. Waybar — *Nitro HUD Capsule* (5 Cápsulas Semânticas)
Em vez de dezenas de pílulas soltas que espremem telas de notebook com escala fracionária (`1.5x`), os módulos são agrupados em **5 cápsulas limpas** usando `group/*` e `drawer` nativos:

```text
┌─────────────────────────────┐      ┌──────────────────────┐      ┌───────────────┬──────────────────────────────┬───────────┐
│ [1][2][3] │ 󰚩 Janela Ativa  │      │  21:15 │ 󰓇 Spotify  │      │ 󰓅 53°C (Hover)│  65%  󰃠 80%   Rede  󰂱  󰁹 │ Tray │   │
└─────────────────────────────┘      └──────────────────────┘      └───────────────┴──────────────────────────────┴───────────┘
        group/nav (Esq)                 group/center-hud            group/nitro         group/control (Dir)        group/sys
```

* **`group/nav`:** Workspaces com gradiente dinâmico + título da janela ativa com ícones automáticos (`rewrite` para Brave, Firefox, Chrome, VS Code, Antigravity, Anki, Kitty e Alacritty).
* **`group/center-hud`:** Relógio com calendário mensal interativo no hover + mini-player nativo **MPRIS/Spotify** (oculta-se automaticamente quando nenhum áudio está em reprodução).
* **`group/nitro` (Telemetria Acer NitroSense com Gaveta `drawer`):**
  * **Visão compacta:** Exibe o perfil de energia ativo + temperatura do pacote da CPU (`coretemp`). **1 clique** alterna instantaneamente entre *Eco* (`󰌪`) ▸ *Equilibrado* (`󰓅`) ▸ *Nitro Performance* (`󰈸 NITRO`) via `powerprofilesctl`.
  * **Hover (gaveta deslizante):** Revela telemetria da **GPU dedicada NVIDIA** (`nitro-gpu.sh`), **CPU %** e **RAM %** sem poluir a barra em repouso.
  * **Proteção de Bateria PCI-Runtime:** `nitro-gpu.sh` inspeciona `/sys/bus/pci/devices/0000:01:00.0/power/runtime_status` antes de invocar `nvidia-smi`. Se a dGPU estiver suspensa na bateria, exibe `󰢮 Idle` **sem acordar a placa dedicada**.
* **`group/control`:** Volume (`PipeWire`/`PulseAudio`), brilho (`intel_backlight`), Wi-Fi, Bluetooth compacto com porcentagem de bateria do fone e bateria do notebook.
* **`group/sys`:** Bandeja do sistema (`tray`) e menu rápido de energia via `Wofi`.

### 2. Calibração Independente Dual-Monitor
O `config.jsonc` separa a geometria por saída mantendo uma única base compartilhada (`modules-shared.jsonc`):
* **Tela integrada (`eDP-1`, escala `1.5x` / `1280×720` lógicos):** Barra compacta de `36px` + tipografia ajustada em `window#waybar.eDP-1`.
* **Monitor externo (`HDMI-A-1` e demais saídas, escala `1.0x` / `1920×1080`):** Barra de `42px` alinhada ao pixel com as margens das janelas (`gaps_out`) do Hyprland.

### 3. Rotação de Wallpapers (10 min) + Adaptação Dinâmica de Cores
O motor `local/bin/nitro-wallpaper-sync.py` (acionado automaticamente a cada **10 minutos** por um `systemd --user` timer ou manualmente via `Super + Shift + W`) lê todas as imagens de `~/Pictures` e extrai o matiz cromático dominante em espaço **HSV** (ponderado por saturação e brilho):
* **Wallpapers azuis / gelo** adaptam toda a interface para tons safira/ciano-gelo (`#2aa2ed`, `#5198ed`, `#1c53ed`).
* **Wallpapers vermelhos / escuros** adaptam a interface para tons carmesim Acer Nitro (`#ed1c29`, `#ea2f1c`).
* **Sincronização simultânea e sem piscar a tela:**
  1. `hyprpaper`: Aplica imagens Full HD/4K nativas diretamente nos dois monitores (e cria fundo 16:9 desfocado automático caso encontre alguma imagem vertical).
  2. **Waybar** (`colors-dynamic.css`) + **Wofi** (`wofi-power.css`): Recarregados via `SIGUSR2`.
  3. **Bordas das janelas no Hyprland** (`colors-dynamic.lua`): Gradiente ativo a `45°` + borda inativa harmonizada.
  4. **Menus de Ícones Rofi** (`colors-dynamic.rasi`): App Launcher (`Super + A`), menu rápido de Wi-Fi (`Super + N`) e menu rápido de Bluetooth (`Super + B`).

---

## Controles e Atalhos

| Elemento / Atalho | Ação Principal (Clique Esquerdo / Tecla) | Ação Secundária (Clique Direito / Scroll) |
|---|---|---|
| `Super + W` | Ocultar / Mostrar Waybar (Toggle) | — |
| `Super + Shift + W` | Pular para o próximo wallpaper + atualizar cores | — |
| `Super + A` / `Super + R` | App Launcher Rofi (com bordas dinâmicas) | — |
| `Super + N` / Ícone **Wi-Fi** | Menu Rofi de Wi-Fi & Modo Avião (`wifi-menu.sh`) | Abrir `nm-connection-editor` |
| `Super + B` / Ícone **Bluetooth** | Menu Rofi simples de Bluetooth (`bluetooth-menu.sh`) | Abrir janela gráfica `blueman-manager` |
| Cápsula **NitroSense** | Alternar perfil (`Eco` ▸ `Equilibrado` ▸ `Nitro`) | Hover expande `GPU / CPU / RAM`; clique abre `htop` / `nvidia-smi` |
| Mini-player **MPRIS** | Play / Pause (`playerctl`) | Direito: Próxima faixa · Meio: Faixa anterior |
| Ícone **Áudio** | Abrir `pavucontrol` | Direito: Alternar Mudo (`wpctl`) · Scroll: Volume ±5% |
| Ícone **Brilho** | — | Scroll: Brilho da tela ±5% |
| Botão **Power (``)** | Abrir menu de energia (`power-menu.sh`) | — |

---

## Estrutura do Repositório

```text
.
├── install.sh                              # Instalador seguro com backup automático (.bak)
├── config/
│   ├── hypr/
│   │   ├── colors-dynamic.lua              # Paleta dinâmica de bordas carregada pelo Hyprland Lua
│   │   ├── hyprland-integration.lua        # Trecho de integração para ~/.config/hypr/hyprland.lua
│   │   └── hyprpaper.conf                  # Configuração base do hyprpaper
│   ├── rofi/
│   │   ├── applauncher.rasi                # Launcher de aplicativos com paleta dinâmica
│   │   ├── bluetooth.rasi                  # Tema do gerenciador rápido de Bluetooth
│   │   ├── colors-dynamic.rasi             # Variáveis geradas automaticamente por wallpaper
│   │   ├── config.rasi                     # Configuração principal Rofi
│   │   ├── wifi-password.rasi              # Prompt de senha Wi-Fi
│   │   └── wifi.rasi                       # Tema do gerenciador rápido de Wi-Fi
│   ├── systemd/user/
│   │   ├── nitro-wallpaper.service         # Serviço oneshot de troca e sincronização
│   │   └── nitro-wallpaper.timer           # Timer systemd --user (disparo a cada 10 minutos)
│   └── waybar/
│       ├── colors-dynamic.css              # Tokens GTK3 CSS gerados por wallpaper
│       ├── config.jsonc                    # Geometria por monitor (eDP-1 36px / Externo 42px)
│       ├── modules-shared.jsonc            # Definição das 5 cápsulas e módulos
│       ├── power-menu.sh                   # Menu de sessão/energia via Wofi
│       ├── style.css                       # Design System GTK3 CSS Nitro HUD Capsule
│       ├── wofi-power.css                  # Tema dinâmico do menu de energia
│       └── scripts/
│           ├── launch.sh                   # Gerenciador start / reload / toggle
│           ├── nitro-gpu.sh                # Telemetria NVIDIA PCI-Runtime safe
│           └── nitro-sense.sh              # Perfil powerprofilesctl + temperatura CPU
└── local/bin/
    ├── bluetooth-menu.sh                   # Menu Rofi intuitivo para dispositivos Bluetooth
    ├── nitro-wallpaper-sync.py             # Motor Python/Pillow de wallpapers e cores dinâmicas
    └── wifi-menu.sh                        # Menu Rofi de redes Wi-Fi 2.4/5GHz e Modo Avião
```

---

## Dependências (Arch Linux)

```bash
sudo pacman -S waybar hyprland hyprpaper rofi wofi python python-pillow \
    power-profiles-daemon brightnessctl playerctl pavucontrol wireplumber \
    networkmanager network-manager-applet bluez bluez-utils blueman \
    libnotify htop kitty ttf-jetbrains-mono-nerd
```
*(Para GPUs híbridas NVIDIA, o pacote `nvidia-utils` fornece o `nvidia-smi` usado pelo `nitro-gpu.sh`).*

---

## Instalação

1. Clone o repositório e execute o instalador (ele cria backups `.bak.<timestamp>` automáticos caso você já possua arquivos anteriores):
   ```bash
   git clone https://github.com/Luan3451/acer-nitro-hyprland-waybar.git
   cd acer-nitro-hyprland-waybar
   chmod +x install.sh
   ./install.sh
   ```
2. Coloque seus wallpapers favoritos (Full HD / 4K, `.png`, `.jpg` ou `.webp`) na pasta `~/Pictures`.
3. Adicione os trechos de [`config/hypr/hyprland-integration.lua`](config/hypr/hyprland-integration.lua) ao seu `~/.config/hypr/hyprland.lua`.
4. Aplique o primeiro ciclo imediatamente:
   ```bash
   ~/.local/bin/nitro-wallpaper-sync.py --next --notify
   ~/.config/waybar/scripts/launch.sh --reload
   ```

---

## Licença

Distribuído sob a licença [MIT](LICENSE).
