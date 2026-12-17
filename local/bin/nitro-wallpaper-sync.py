#!/usr/bin/env python3
"""
nitro-wallpaper-sync.py
Rotação inteligente de wallpapers (~/Pictures) + Adaptação dinâmica de cores
para Waybar, Hyprland (bordas das janelas), Rofi (App Launcher / Wi-Fi / BT) e Wofi.
"""

import argparse
import colorsys
import hashlib
import json
import os
import signal
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

HOME = Path.home()
PICTURES_DIR = HOME / "Pictures"
FALLBACK_WALL = Path("/usr/share/hypr/wall2.png")

CACHE_DIR = HOME / ".cache" / "nitro-wallpapers"
FRAMES_DIR = CACHE_DIR / "frames"
STATE_FILE = CACHE_DIR / "state.json"

WAYBAR_COLORS = HOME / ".config" / "waybar" / "colors-dynamic.css"
ROFI_COLORS = HOME / ".config" / "rofi" / "colors-dynamic.rasi"
HYPR_COLORS = HOME / ".config" / "hypr" / "colors-dynamic.lua"
HYPRPAPER_CONF = HOME / ".config" / "hypr" / "hyprpaper.conf"

VALID_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif"}
TARGET_SIZE = (1920, 1080)


def ensure_hypr_env() -> dict:
    env = os.environ.copy()
    uid = os.getuid()
    runtime_dir = env.get("XDG_RUNTIME_DIR") or f"/run/user/{uid}"
    env["XDG_RUNTIME_DIR"] = runtime_dir

    hypr_dir = Path(runtime_dir) / "hypr"
    sig = env.get("HYPRLAND_INSTANCE_SIGNATURE")
    if (not sig or not (hypr_dir / sig).exists()) and hypr_dir.is_dir():
        candidates = sorted(
            [p for p in hypr_dir.iterdir() if p.is_dir()],
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        for cand in candidates:
            if (cand / ".socket.sock").exists():
                env["HYPRLAND_INSTANCE_SIGNATURE"] = cand.name
                break
    return env


def list_wallpapers() -> list[Path]:
    walls = []
    if PICTURES_DIR.is_dir():
        for entry in sorted(PICTURES_DIR.iterdir(), key=lambda p: p.name.lower()):
            if entry.is_file() and not entry.name.startswith("."):
                if entry.suffix.lower() in VALID_EXTS:
                    walls.append(entry)
    if not walls and FALLBACK_WALL.is_file():
        walls.append(FALLBACK_WALL)
    return walls


def prepare_canvas(src: Path) -> Path:
    with Image.open(src) as im:
        w, h = im.size
        is_anim = getattr(im, "is_animated", False)

    # Se já for horizontal em alta resolução (>= 1920px) e estático, usa o arquivo original direto (nitidez máxima 4K/FHD!)
    if not is_anim and src.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"} and w >= 1920 and h <= w:
        return src

    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    st = src.stat()
    digest = hashlib.sha1(f"{src.resolve()}:{st.st_mtime_ns}:{st.st_size}".encode()).hexdigest()[:16]
    dest = FRAMES_DIR / f"{src.stem[:32]}_{digest}.png"
    if dest.is_file():
        return dest

    with Image.open(src) as im:
        if getattr(im, "is_animated", False):
            im.seek(0)
        rgb = im.convert("RGB")
        w, h = rgb.size

        if h > w * 1.05:
            # Imagem vertical (retrato): cria fundo 16:9 desfocado escuro e centraliza a arte inteira
            bg = ImageOps.fit(rgb, TARGET_SIZE, method=Image.Resampling.LANCZOS)
            bg = bg.filter(ImageFilter.GaussianBlur(radius=30))
            bg = ImageEnhance.Brightness(bg).enhance(0.42)

            scale = TARGET_SIZE[1] / float(h)
            fg_w = max(1, int(round(w * scale)))
            fg = rgb.resize((fg_w, TARGET_SIZE[1]), Image.Resampling.LANCZOS)
            offset_x = (TARGET_SIZE[0] - fg_w) // 2
            bg.paste(fg, (offset_x, 0))
            canvas = bg
        else:
            canvas = ImageOps.fit(rgb, TARGET_SIZE, method=Image.Resampling.LANCZOS)
            if w < 1400 or h < 800:
                canvas = canvas.filter(ImageFilter.UnsharpMask(radius=1.3, percent=110, threshold=3))

        tmp = dest.with_suffix(".tmp.png")
        canvas.save(tmp, format="PNG", optimize=False)
        tmp.replace(dest)

    # Limpar caches antigos se passar de 30 arquivos
    cached = sorted(FRAMES_DIR.glob("*.png"), key=lambda p: p.stat().st_mtime, reverse=True)
    for old in cached[30:]:
        try:
            old.unlink()
        except OSError:
            pass

    return dest


def hsv_to_rgb_tuple(h: float, s: float, v: float) -> tuple[int, int, int]:
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0.0, min(1.0, s)), max(0.0, min(1.0, v)))
    return int(round(r * 255)), int(round(g * 255)), int(round(b * 255))


def rgb_to_hex(rgb: tuple[int, int, int], prefix: str = "#") -> str:
    return f"{prefix}{rgb[0]:02x}{rgb[1]:02x}{rgb[2]:02x}"


def extract_palette(src: Path) -> dict:
    with Image.open(src) as im:
        if getattr(im, "is_animated", False):
            im.seek(0)
        small = im.convert("RGB").resize((96, 96), Image.Resampling.BILINEAR)
        raw = small.tobytes()

    num_buckets = 12
    buckets = [0.0] * num_buckets
    sin_sum = [0.0] * num_buckets
    cos_sum = [0.0] * num_buckets
    sat_sum = [0.0] * num_buckets

    import math

    for i in range(0, len(raw), 3):
        r, g, b = raw[i] / 255.0, raw[i + 1] / 255.0, raw[i + 2] / 255.0
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s >= 0.14 and 0.15 <= v <= 0.99:
            weight = (s ** 1.35) * (v ** 0.95)
            idx = int(h * num_buckets) % num_buckets
            angle = h * 2.0 * math.pi
            buckets[idx] += weight
            sin_sum[idx] += math.sin(angle) * weight
            cos_sum[idx] += math.cos(angle) * weight
            sat_sum[idx] += s * weight

    best = max(range(num_buckets), key=lambda idx: buckets[idx])
    if buckets[best] < 4.0:
        # Wallpaper monocromático -> fallback Carmesim Nitro
        hue = 356.0 / 360.0
        sat = 0.80
    else:
        # Suaviza com buckets vizinhos para transições de matiz naturais
        neigh = [(best - 1) % num_buckets, best, (best + 1) % num_buckets]
        total_w = sum(buckets[k] for k in neigh if buckets[k] >= buckets[best] * 0.25)
        s_sin = sum(sin_sum[k] for k in neigh if buckets[k] >= buckets[best] * 0.25)
        s_cos = sum(cos_sum[k] for k in neigh if buckets[k] >= buckets[best] * 0.25)
        s_sat = sum(sat_sum[k] for k in neigh if buckets[k] >= buckets[best] * 0.25)

        angle = math.atan2(s_sin, s_cos)
        if angle < 0:
            angle += 2.0 * math.pi
        hue = angle / (2.0 * math.pi)
        avg_sat = s_sat / max(total_w, 1e-6)
        sat = max(0.66, min(0.88, avg_sat * 1.35))

    main_rgb = hsv_to_rgb_tuple(hue, sat, 0.93)
    deep_rgb = hsv_to_rgb_tuple(hue, min(0.95, sat + 0.08), 0.56)
    light_rgb = hsv_to_rgb_tuple(hue, max(0.42, sat - 0.20), 1.00)

    bar_rgb = hsv_to_rgb_tuple(hue, 0.30, 0.075)
    cap_rgb = hsv_to_rgb_tuple(hue, 0.26, 0.13)
    hov_rgb = hsv_to_rgb_tuple(hue, 0.28, 0.21)
    inact_rgb = hsv_to_rgb_tuple(hue, 0.25, 0.23)

    return {
        "hue_deg": int(round(hue * 360)) % 360,
        "main_rgb": main_rgb,
        "deep_rgb": deep_rgb,
        "light_rgb": light_rgb,
        "bar_rgb": bar_rgb,
        "cap_rgb": cap_rgb,
        "hov_rgb": hov_rgb,
        "inact_rgb": inact_rgb,
        "main_hex": rgb_to_hex(main_rgb),
        "deep_hex": rgb_to_hex(deep_rgb),
        "light_hex": rgb_to_hex(light_rgb),
        "main_raw": rgb_to_hex(main_rgb, ""),
        "deep_raw": rgb_to_hex(deep_rgb, ""),
        "light_raw": rgb_to_hex(light_rgb, ""),
        "inact_raw": rgb_to_hex(inact_rgb, ""),
    }


def write_atomic(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(content, encoding="utf-8")
    tmp.replace(path)


def write_theme_files(pal: dict, rendered_wall: Path) -> None:
    mr, mg, mb = pal["main_rgb"]
    br, bg, bb = pal["bar_rgb"]
    cr, cg, cb = pal["cap_rgb"]
    hr, hg, hb = pal["hov_rgb"]

    waybar_css = f"""/* Gerado automaticamente por nitro-wallpaper-sync.py (Hue {pal['hue_deg']}°) */
@define-color nitro-bg         rgba({br}, {bg}, {bb}, 0.90);
@define-color capsule-bg       rgba({cr}, {cg}, {cb}, 0.88);
@define-color capsule-hover    rgba({hr}, {hg}, {hb}, 0.95);
@define-color accent-main      {pal['main_hex']};
@define-color accent-deep      {pal['deep_hex']};
@define-color accent-light     {pal['light_hex']};
@define-color accent-glow      rgba({mr}, {mg}, {mb}, 0.42);
@define-color accent-border    rgba({mr}, {mg}, {mb}, 0.46);
@define-color accent-hover-bg  rgba({mr}, {mg}, {mb}, 0.24);
@define-color accent-soft      rgba({mr}, {mg}, {mb}, 0.14);
"""
    write_atomic(WAYBAR_COLORS, waybar_css)

    rofi_rasi = f"""/* Gerado automaticamente por nitro-wallpaper-sync.py (Hue {pal['hue_deg']}°) */
* {{
    accent-main:      {pal['main_hex']};
    accent-light:     {pal['light_hex']};
    accent-border:    rgba({mr}, {mg}, {mb}, 0.36);
    win-bg:           rgba({br}, {bg}, {bb}, 0.96);
    bar-bg:           rgba({cr}, {cg}, {cb}, 0.90);
}}
"""
    write_atomic(ROFI_COLORS, rofi_rasi)

    hypr_lua = f"""-- Gerado automaticamente por nitro-wallpaper-sync.py (Hue {pal['hue_deg']}°)
return {{
    active   = {{ "rgba({pal['main_raw']}ee)", "rgba({pal['light_raw']}ee)", "rgba({pal['deep_raw']}ee)" }},
    inactive = "rgba({pal['inact_raw']}cc)",
}}
"""
    write_atomic(HYPR_COLORS, hypr_lua)

    hyprpaper_txt = f"""splash = false

wallpaper {{
    monitor =
    path = {rendered_wall}
    fit_mode = cover
}}
"""
    write_atomic(HYPRPAPER_CONF, hyprpaper_txt)


def apply_live(pal: dict, rendered_wall: Path, env: dict) -> None:
    # 1. Garantir que hyprpaper esteja rodando
    if subprocess.run(["pgrep", "-x", "hyprpaper"], stdout=subprocess.DEVNULL).returncode != 0:
        subprocess.Popen(["hyprpaper"], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        import time
        time.sleep(0.4)

    # 2. Descobrir monitores ativos e trocar wallpaper sem piscar
    monitors = ["eDP-1", "HDMI-A-1"]
    res = subprocess.run(["hyprctl", "monitors"], env=env, capture_output=True, text=True)
    if res.returncode == 0 and res.stdout:
        parsed = [
            line.split()[1]
            for line in res.stdout.splitlines()
            if line.startswith("Monitor ") and len(line.split()) >= 2
        ]
        if parsed:
            monitors = parsed

    for mon in monitors:
        subprocess.run(
            ["hyprctl", "hyprpaper", "wallpaper", f"{mon},{rendered_wall},cover"],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    # 3. Atualizar bordas das janelas abertas no Hyprland (modo Lua recarrega colors-dynamic.lua em <10ms)
    subprocess.run(
        ["hyprctl", "reload"],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    # 4. Recarregar CSS da Waybar em memória via SIGUSR2 (zero flicker!)
    pids_res = subprocess.run(["pgrep", "-x", "waybar"], capture_output=True, text=True)
    if pids_res.returncode == 0:
        for line in pids_res.stdout.splitlines():
            line = line.strip()
            if line.isdigit():
                try:
                    os.kill(int(line), signal.SIGUSR2)
                except OSError:
                    pass


def load_state() -> dict:
    if STATE_FILE.is_file():
        try:
            return json.loads(STATE_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {"index": -1, "current": ""}


def save_state(state: dict) -> None:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    write_atomic(STATE_FILE, json.dumps(state, indent=2, ensure_ascii=False))


def main() -> int:
    parser = argparse.ArgumentParser(description="Rotação de wallpapers + cores dinâmicas Waybar/Hyprland/Rofi")
    parser.add_argument("--next", action="store_true", help="Avança para o próximo wallpaper da pasta ~/Pictures")
    parser.add_argument("--restore", action="store_true", help="Reaplica o último wallpaper salvo")
    parser.add_argument("--set", type=str, default="", help="Define um wallpaper específico (nome ou caminho)")
    parser.add_argument("--notify", action="store_true", help="Exibe notificação desktop ao trocar")
    args = parser.parse_args()

    walls = list_wallpapers()
    if not walls:
        print("Nenhum wallpaper encontrado.", file=sys.stderr)
        return 1

    state = load_state()
    chosen: Path | None = None

    if args.set:
        cand = Path(args.set).expanduser()
        if not cand.is_file():
            cand = PICTURES_DIR / args.set
        if cand.is_file():
            chosen = cand
            for idx, w in enumerate(walls):
                if w.resolve() == chosen.resolve():
                    state["index"] = idx
                    break
        else:
            print(f"Arquivo não encontrado: {args.set}", file=sys.stderr)
            return 1
    elif args.restore and state.get("current") and Path(state["current"]).is_file():
        chosen = Path(state["current"])
    else:
        # Avança para o próximo wallpaper na lista ordenada (sem repetir o atual)
        cur_path = state.get("current", "")
        cur_idx = state.get("index", -1)
        for idx, w in enumerate(walls):
            if str(w) == cur_path:
                cur_idx = idx
                break
        next_idx = (cur_idx + 1) % len(walls)
        chosen = walls[next_idx]
        state["index"] = next_idx

    rendered = prepare_canvas(chosen)
    pal = extract_palette(chosen)
    write_theme_files(pal, rendered)

    env = ensure_hypr_env()
    apply_live(pal, rendered, env)

    state["current"] = str(chosen)
    state["rendered"] = str(rendered)
    state["accent"] = pal["main_hex"]
    state["hue_deg"] = pal["hue_deg"]
    save_state(state)

    if args.notify:
        subprocess.run(
            [
                "notify-send",
                "-a",
                "Nitro Wallpaper",
                "-u",
                "low",
                "-t",
                "2400",
                "-h",
                "string:x-canonical-private-synchronous:nitro-wall",
                "󰸉  Wallpaper & Tema Atualizados",
                f"{chosen.name}\nCor de destaque: {pal['main_hex']}",
            ],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    print(f"OK: {chosen.name} -> accent {pal['main_hex']} (hue {pal['hue_deg']}°)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
