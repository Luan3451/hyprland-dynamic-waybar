# Hyprland Dynamic Waybar & Wallpaper Color Engine

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-58E1FF?style=flat-square&logo=hyprland&logoColor=black)
![Waybar](https://img.shields.io/badge/Waybar_v0.16+-292A37?style=flat-square)
![GTK3](https://img.shields.io/badge/GTK3_CSS-4A86CF?style=flat-square)
![Python](https://img.shields.io/badge/Python_3_%2B_Pillow-3776AB?style=flat-square&logo=python&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-3b82f6?style=flat-square)

Setup modular e adaptativo de **Waybar em Cápsulas HUD** + **Motor Dinâmico de Wallpapers e Cores** para **Hyprland / Wayland**. A barra, as bordas das janelas abertas e todos os menus de ícones (**Rofi** e **Wofi**) extraem e acompanham automaticamente a cor dominante do seu papel de parede — funcionando em qualquer desktop ou notebook Linux (**Intel**, **AMD Ryzen** e **GPUs híbridas NVIDIA**).

---

## Prévia Real — Adaptação Automática de Cores

![Tema Azul Safira](assets/preview-sapphire-blue.jpg)

| Wallpaper Vermelho ▸ Tema Carmesim (`#ed1c29`) | Wallpaper Gelo ▸ Tema Ciano Glacial (`#2aa2ed`) |
| :---: | :---: |
| ![Tema Carmesim](assets/preview-crimson-red.jpg) | ![Tema Ciano Gelo](assets/preview-glacial-ice.jpg) |

> A mesma configuração de `style.css` se transforma automaticamente sem reiniciar a sessão: o workspace ativo, o friso superior do dock, a cápsula de telemetria, o sublinhado do relógio, o Bluetooth, o botão Power, as bordas das janelas do Hyprland e o App Launcher Rofi mudam juntos a cada troca de wallpaper.

---

## Principais Recursos

### 1. Arquitetura em 5 Cápsulas Semânticas (`group` + `drawer`)
Em vez de dezenas de pílulas soltas que poluem a barra ou espremem telas de notebook com escala fracionária (`1.25x` / `1.5x`), os módulos ficam organizados em **5 cápsulas limpas**:

1. **Navegação (`group/nav` — Esquerda):** Workspaces com gradiente dinâmico + janela ativa com ícones automáticos (`Brave`, `Firefox`, `Chrome`, `VS Code`, `Antigravity`, `Anki`, `Kitty`, `Alacritty`).
2. **HUD Central (`group/center-hud` — Centro):** Relógio com calendário mensal interativo no hover + mini-player nativo **MPRIS / Spotify** (oculta-se sozinho quando nenhum player está aberto).
3. **Telemetria & Energia (`group/nitro` — Direita, com Gaveta `drawer`):**
   * **Visão padrão:** Mostra o perfil de energia atual + temperatura da CPU (autodeteção automática para **Intel `coretemp`** e **AMD Ryzen `k10temp`/`zenpower`**). **1 clique** alterna entre *Eco* (`󰌪`) ▸ *Equilibrado* (`󰓅`) ▸ *Turbo/Performance* (`󰈸`) via `powerprofilesctl`.
   * **Ao passar o mouse (`drawer`):** Desliza suavemente revelando **GPU (Temp / Uso %)**, **CPU %** e **RAM %**.
   * **Compatibilidade Universal de GPU (Battery-Safe):** Detecta automaticamente GPUs dedicadas **NVIDIA** via barramento PCI (respeitando `power/runtime_status` para exibir `Idle` **sem acordar a placa na bateria**) e faz fallback nativo para **AMD Radeon / Intel** via `sysfs DRM`.
4. **Conectividade & Controle (`group/control` — Direita):** Volume (`PipeWire`/`PulseAudio`), brilho da tela (autodeteção `intel_backlight` / `amdgpu_bl*`), Wi-Fi, Bluetooth compacto com bateria do fone e bateria do notebook.
5. **Sistema (`group/sys` — Direita):** Bandeja do sistema (`tray`) + botão Power conectado ao menu `Wofi`.

### 2. Menus Rápidos em Português (Rofi + Wofi Sincronizados)
* **App Launcher (`Super + A`):** Grade de aplicativos com ícones e bordas sincronizadas com o wallpaper atual.
* **Gerenciador Bluetooth (`Super + B` ou clique no ícone BT):** Lista limpa apenas com seus dispositivos salvos e porcentagem de bateria (sem poluição de endereços MAC anônimos), busca rápida de 5s que desliga o scan ao terminar e integração com `blueman-manager` no clique direito.
* **Gerenciador Wi-Fi (`Super + N` ou clique no ícone Wi-Fi):** Lista redes 2.4 / 5 GHz, intensidade de sinal, Modo Avião e conexão em 1 clique sem duplicar perfis do NetworkManager.

### 3. Motor de Wallpapers & Cores (`nitro-wallpaper-sync.py`)
* Lê automaticamente qualquer imagem `.png`, `.jpg`, `.jpeg`, `.webp` ou `.gif` colocada em `~/Pictures`.
* Imagens Full HD / 4K horizontais são entregues diretamente ao `hyprpaper` com nitidez nativa; imagens verticais ganham automaticamente um fundo 16:9 desfocado escuro para não cortar a arte.
* Timer `systemd --user` configurado para rotacionar a cada **10 minutos** (ou instantaneamente pelo atalho `Super + Shift + W`).

---

## Atalhos e Interações com o Mouse

| Elemento / Atalho | Ação Principal (Clique Esquerdo / Tecla) | Ação Secundária (Clique Direito / Scroll) |
|---|---|---|
| `Super + W` | Ocultar / Mostrar Waybar (Toggle) | — |
| `Super + Shift + W` | Pular para o próximo wallpaper + atualizar cores | — |
| `Super + A` / `Super + R` | App Launcher Rofi (com paleta dinâmica) | — |
| `Super + N` / Ícone **Wi-Fi** | Menu Rofi de Wi-Fi & Modo Avião (`wifi-menu.sh`) | Abrir `nm-connection-editor` |
| `Super + B` / Ícone **Bluetooth** | Menu Rofi simples de Bluetooth (`bluetooth-menu.sh`) | Abrir janela gráfica `blueman-manager` |
| Cápsula **Telemetria** | Alternar perfil (`Eco` ▸ `Equilibrado` ▸ `Turbo`) | Hover expande `GPU / CPU / RAM`; clique abre `htop` / `nvidia-smi` |
| Mini-player **MPRIS** | Play / Pause (`playerctl`) | Direito: Próxima faixa · Meio: Faixa anterior |
| Ícone **Áudio** | Abrir `pavucontrol` | Direito: Alternar Mudo (`wpctl`) · Scroll: Volume ±5% |
| Ícone **Brilho** | — | Scroll: Brilho da tela ±5% |
| Botão **Power (``)** | Abrir menu de energia (`power-menu.sh`) | — |

---

## Instalação Rápida

### 1. Instalar dependências (Arch Linux)
```bash
sudo pacman -S waybar hyprland hyprpaper rofi wofi python python-pillow \
    power-profiles-daemon brightnessctl playerctl pavucontrol wireplumber \
    networkmanager network-manager-applet bluez bluez-utils blueman \
    libnotify htop kitty ttf-jetbrains-mono-nerd
```
*(Usuários com GPU NVIDIA dedicada devem ter `nvidia-utils` instalado para leitura do `nvidia-smi`; GPUs AMD e Intel funcionam nativamente pelo kernel).*

### 2. Clonar e rodar o instalador (com backup automático)
O script `install.sh` cria cópias `.bak.<timestamp>` de qualquer configuração existente antes de instalar:
```bash
git clone https://github.com/Luan3451/hyprland-dynamic-waybar.git
cd hyprland-dynamic-waybar
chmod +x install.sh
./install.sh
```

### 3. Integrar ao Hyprland e aplicar o primeiro tema
1. Coloque seus wallpapers em `~/Pictures`.
2. Copie os atalhos e o carregamento de bordas dinâmicas de [`config/hypr/hyprland-integration.lua`](config/hypr/hyprland-integration.lua) para o seu `~/.config/hypr/hyprland.lua` *(Hyprland `>= 0.57`)* — ou adapte os mesmos comandos `exec-once` e `bind` no `hyprland.conf` tradicional.
3. Aplique imediatamente:
   ```bash
   ~/.local/bin/nitro-wallpaper-sync.py --next --notify
   ~/.config/waybar/scripts/launch.sh --reload
   ```

---

## Como Adaptar para a Sua Máquina

* **Monitores (Notebook, Desktop de 1 tela ou Dual-Monitor):**
  O [`config/waybar/config.jsonc`](config/waybar/config.jsonc) já vem pronto para **qualquer cenário**:
  * O primeiro bloco aplica altura compacta (`36px`) apenas se existir uma tela interna `eDP-1` (comum em notebooks com escala `1.25x`–`1.5x`).
  * O segundo bloco (`"output": ["!eDP-1", "*"]`) atende **automaticamente qualquer monitor externo ou PC de mesa** (`DP-1`, `HDMI-A-1`, `DVI`, etc.) com `42px` de altura — você não precisa editar nomes de saída para a barra aparecer!
  * Para conferir o nome das suas telas e ajustar regras de workspaces no Hyprland, rode `hyprctl monitors`.
* **Alterar o tempo de troca dos wallpapers:**
  Edite `OnActiveSec` e `OnUnitActiveSec` em `~/.config/systemd/user/nitro-wallpaper.timer` (ex.: `5min`, `10min`, `30min`) e recarregue com:
  ```bash
  systemctl --user daemon-reload && systemctl --user restart nitro-wallpaper.timer
  ```
* **Fixar um wallpaper específico manualmente:**
  ```bash
  ~/.local/bin/nitro-wallpaper-sync.py --set nome-da-imagem.jpg --notify
  ```

---

## Estrutura do Repositório

```text
.
├── assets/                                 # Screenshots reais mostrando a adaptação dinâmica
├── install.sh                              # Instalador seguro com backup automático (.bak)
├── config/
│   ├── hypr/
│   │   ├── colors-dynamic.lua              # Paleta dinâmica de bordas carregada pelo Hyprland
│   │   ├── hyprland-integration.lua        # Integração pronta para ~/.config/hypr/hyprland.lua
│   │   └── hyprpaper.conf                  # Configuração base do hyprpaper
│   ├── rofi/                               # Temas dinâmicos (App Launcher, Bluetooth e Wi-Fi)
│   ├── systemd/user/                       # Serviço e Timer de rotação automática (10 min)
│   └── waybar/                             # Design System GTK3 CSS + Módulos em 5 Cápsulas
└── local/bin/
    ├── bluetooth-menu.sh                   # Menu Rofi intuitivo de Bluetooth
    ├── nitro-wallpaper-sync.py             # Motor Python/Pillow de wallpapers e cores HSV
    └── wifi-menu.sh                        # Menu Rofi de redes Wi-Fi 2.4/5GHz e Modo Avião
```

---

## Licença

Distribuído sob a licença [MIT](LICENSE).
