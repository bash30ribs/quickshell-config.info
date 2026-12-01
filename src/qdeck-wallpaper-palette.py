#!/usr/bin/env python3
"""
QDeck Dynamic Wallpaper & Album Art Color Extractor
Extracts dominant, primary accent, secondary accent, and optical glass tokens
from the active wallpaper or current media album cover using shared quantization math.
"""

import colorsys
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request
from collections import Counter
from PIL import Image


def hex_to_rgb(h):
    h = h.lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(r, g, b):
    return f"#{int(max(0, min(255, round(r)))):02x}{int(max(0, min(255, round(g)))):02x}{int(max(0, min(255, round(b)))):02x}"


def blend_hex(h1, h2, w1=0.5):
    try:
        rgb1 = hex_to_rgb(h1)
        rgb2 = hex_to_rgb(h2)
        w2 = 1.0 - w1
        return rgb_to_hex(
            rgb1[0] * w1 + rgb2[0] * w2,
            rgb1[1] * w1 + rgb2[1] * w2,
            rgb1[2] * w1 + rgb2[2] * w2,
        )
    except Exception:
        return h1


def hue_distance(h1, h2):
    d = abs(h1 - h2)
    return min(d, 1.0 - d)


def extract_image_palette(im_rgb, measure_top_lum=True):
    """Extract tuned accent, secondary accent, dominant tone, and top-region luminance."""
    w, h = im_rgb.size
    top_area_luminance = 45.0
    if measure_top_lum and w > 0 and h > 0:
        top_crop = im_rgb.crop((0, 0, w, min(60, h)))
        top_crop.thumbnail((80, 20))
        top_data = list(
            top_crop.get_flattened_data()
            if hasattr(top_crop, "get_flattened_data")
            else top_crop.getdata()
        )
        if top_data:
            lum_sum = sum(0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2] for p in top_data)
            top_area_luminance = lum_sum / len(top_data)

    im_thumb = im_rgb.copy()
    im_thumb.thumbnail((160, 160))
    quantized = im_thumb.quantize(colors=32, method=Image.MEDIANCUT)
    raw_palette = quantized.getpalette()[: 32 * 3]
    raw_data = (
        quantized.get_flattened_data()
        if hasattr(quantized, "get_flattened_data")
        else quantized.getdata()
    )
    color_counts = Counter(raw_data)

    candidates = []
    dominant_raw = None
    max_raw_count = 0
    dominant_chromatic = None
    max_chrom_score = -1.0

    for idx, count in color_counts.items():
        r = raw_palette[idx * 3]
        g = raw_palette[idx * 3 + 1]
        b = raw_palette[idx * 3 + 2]
        h_val, s_val, v_val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)

        if count > max_raw_count:
            max_raw_count = count
            dominant_raw = rgb_to_hex(r, g, b)

        # Prefer a real chromatic surface tone over pure black shadows for dominant glass wash
        if v_val >= 0.08:
            chrom_score = (count**0.65) * (0.35 + s_val * 1.4)
            if chrom_score > max_chrom_score:
                max_chrom_score = chrom_score
                dominant_chromatic = rgb_to_hex(r, g, b)

        if s_val >= 0.12 and v_val >= 0.15:
            sat_weight = s_val**0.8
            val_weight = 1.0 - abs(v_val - 0.72)
            score = (count**0.5) * (sat_weight * 2.2 + val_weight)
            candidates.append((score, r, g, b, h_val, s_val, v_val, count))

    candidates.sort(key=lambda x: x[0], reverse=True)

    extracted_accent = None
    extracted_secondary = None
    if candidates:
        best = candidates[0]
        h_val, s_val, v_val = best[4], best[5], best[6]
        s_tuned = max(0.56, min(0.88, s_val * 1.40))
        v_tuned = max(0.84, min(0.96, v_val + 0.26))
        r_f, g_f, b_f = colorsys.hsv_to_rgb(h_val, s_tuned, v_tuned)
        extracted_accent = rgb_to_hex(r_f * 255, g_f * 255, b_f * 255)

        # Pick a harmonious distinct secondary color from remaining candidates if available
        for cand in candidates[1:]:
            if hue_distance(h_val, cand[4]) >= 0.08:
                s2 = max(0.42, min(0.82, cand[5] * 1.25))
                v2 = max(0.78, min(0.95, cand[6] + 0.24))
                r2, g2, b2 = colorsys.hsv_to_rgb(cand[4], s2, v2)
                extracted_secondary = rgb_to_hex(r2 * 255, g2 * 255, b2 * 255)
                break

        if not extracted_secondary:
            extracted_secondary = blend_hex(extracted_accent, "#ffffff", 0.55)

    return {
        "accent": extracted_accent,
        "secondary": extracted_secondary,
        "dominant": dominant_chromatic or dominant_raw,
        "top_area_luminance": top_area_luminance,
    }


def detect_active_wallpaper():
    home = os.environ.get("HOME", "/home/ribs")
    for tool in ("awww", "swww"):
        try:
            out = subprocess.check_output([tool, "query"], stderr=subprocess.DEVNULL, text=True)
            for line in out.splitlines():
                if "image:" in line:
                    p = line.split("image:")[-1].strip()
                    if os.path.exists(p):
                        return os.path.realpath(p)
        except Exception:
            pass

    default_link = os.path.join(home, ".config/themes/current/default.png")
    if os.path.exists(default_link):
        return os.path.realpath(default_link)

    return ""


def get_wallpaper_palette(wallpaper_path=None, theme_colors_path=None):
    home = os.environ.get("HOME", "/home/ribs")
    if not wallpaper_path:
        wallpaper_path = detect_active_wallpaper()

    if not theme_colors_path:
        theme_colors_path = os.path.join(home, ".config/themes/current/colors.toml")

    real_theme_path = os.path.realpath(theme_colors_path) if os.path.exists(theme_colors_path) else ""
    real_wp_path = os.path.realpath(wallpaper_path) if (wallpaper_path and os.path.exists(wallpaper_path)) else ""

    theme_tokens = {}
    if real_theme_path and os.path.exists(real_theme_path):
        try:
            with open(real_theme_path, "r", encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith("#") or line.startswith(";"):
                        continue
                    m = re.match(r"^([a-zA-Z0-9_-]+)\s*=\s*[\"']?([#0-9a-zA-Z]+)", line)
                    if m:
                        val = m.group(2)
                        if not val.startswith("#") and len(val) in (3, 6, 8):
                            val = f"#{val}"
                        theme_tokens[m.group(1)] = val
        except Exception:
            pass

    theme_accent = theme_tokens.get("accent", "#7daea3")
    background = theme_tokens.get("background", "#282828")
    dark_background = theme_tokens.get("dark_background", "#1d2021")
    lighter_background = theme_tokens.get("lighter_background", "#3c3836")
    foreground = theme_tokens.get("foreground", "#ebdbb2")
    muted = theme_tokens.get("muted", "#7c6f64")

    try:
        wp_mtime = os.path.getmtime(real_wp_path) if real_wp_path else 0
        th_mtime = os.path.getmtime(real_theme_path) if real_theme_path else 0
    except OSError:
        wp_mtime = 0
        th_mtime = 0

    cache_key = hashlib.md5(f"dyn-v4:{real_theme_path}:{th_mtime}:{real_wp_path}:{wp_mtime}".encode()).hexdigest()
    cache_path = f"/tmp/qs-palette-{cache_key}.json"

    if os.path.exists(cache_path):
        try:
            with open(cache_path, "r", encoding="utf-8") as f:
                cached_data = json.load(f)
                _sync_persistent_palette(home, cached_data)
                return cached_data
        except Exception:
            pass

    extracted = {"accent": None, "secondary": None, "dominant": None, "top_area_luminance": 45.0}
    if real_wp_path and os.path.exists(real_wp_path):
        try:
            with Image.open(real_wp_path) as im:
                extracted = extract_image_palette(im.convert("RGB"), measure_top_lum=True)
        except Exception:
            pass

    final_accent = extracted["accent"] or theme_accent
    final_dominant = extracted["dominant"] or background
    top_area_luminance = extracted["top_area_luminance"]

    is_light_top = top_area_luminance > 95.0
    final_selection = blend_hex(final_accent, dark_background, 0.28)
    glass_tint = blend_hex(final_accent, final_dominant, 0.42)
    glass_crest = blend_hex(final_accent, "#ffffff", 0.35)
    glass_border = blend_hex(final_accent, "#ffffff", 0.30)
    glass_surface = blend_hex(final_dominant, dark_background, 0.32)

    data = {
        "wallpaper": real_wp_path,
        "accent": final_accent,
        "secondary": extracted["secondary"] or blend_hex(final_accent, "#ffffff", 0.55),
        "dominant": final_dominant,
        "background": background,
        "dark_background": dark_background,
        "lighter_background": lighter_background,
        "selection": final_selection,
        "foreground": foreground,
        "muted": muted,
        "border": final_accent,
        "wallpaper_tint": final_dominant,
        "glass_tint": glass_tint,
        "glass_surface": glass_surface,
        "glass_crest": glass_crest,
        "glass_border": glass_border,
        "top_area_luminance": round(top_area_luminance, 1),
        "is_light_wallpaper": is_light_top,
    }

    try:
        with open(cache_path, "w", encoding="utf-8") as f:
            json.dump(data, f)
    except Exception:
        pass

    _sync_persistent_palette(home, data)
    return data


def _sync_persistent_palette(home, data):
    try:
        persistent_dir = os.path.join(home, ".local/state/qdeck")
        os.makedirs(persistent_dir, exist_ok=True)
        persistent_file = os.path.join(persistent_dir, "wallpaper-palette.json")
        tmp_file = persistent_file + ".tmp"
        with open(tmp_file, "w", encoding="utf-8") as pf:
            json.dump(data, pf, indent=2)
            pf.flush()
        os.replace(tmp_file, persistent_file)
    except Exception:
        pass


def get_album_palette(art_source):
    src = str(art_source or "").strip()
    if not src:
        return {"artUrl": "", "valid": False}

    local_path = ""
    if src.startswith("file://"):
        parsed = urllib.parse.urlparse(src)
        local_path = urllib.parse.unquote(parsed.path)
    elif src.startswith("/"):
        local_path = src

    mtime = 0
    if local_path:
        try:
            mtime = os.path.getmtime(local_path)
        except OSError:
            return {"artUrl": src, "valid": False}

    cache_key = hashlib.md5(f"album-v1:{src}:{mtime}".encode()).hexdigest()
    cache_path = f"/tmp/qs-album-palette-{cache_key}.json"
    if os.path.exists(cache_path):
        try:
            with open(cache_path, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            pass

    extracted = None
    try:
        if local_path and os.path.isfile(local_path):
            with Image.open(local_path) as im:
                extracted = extract_image_palette(im.convert("RGB"), measure_top_lum=False)
        elif src.startswith("http://") or src.startswith("https://"):
            req = urllib.request.Request(src, headers={"User-Agent": "QDeck/1.0"})
            with urllib.request.urlopen(req, timeout=2.5) as resp:
                raw = resp.read(8 * 1024 * 1024)
            with Image.open(io.BytesIO(raw)) as im:
                extracted = extract_image_palette(im.convert("RGB"), measure_top_lum=False)
    except Exception:
        extracted = None

    if not extracted or not extracted.get("accent"):
        return {"artUrl": src, "valid": False}

    acc = extracted["accent"]
    dom = extracted["dominant"] or blend_hex(acc, "#0a0d12", 0.25)
    sec = extracted["secondary"] or blend_hex(acc, "#ffffff", 0.60)
    data = {
        "artUrl": src,
        "valid": True,
        "accent": acc,
        "secondary": sec,
        "dominant": dom,
        "glass_tint": blend_hex(acc, dom, 0.45),
        "glass_border": blend_hex(acc, "#ffffff", 0.35),
    }

    try:
        with open(cache_path, "w", encoding="utf-8") as f:
            json.dump(data, f)
    except Exception:
        pass

    return data


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "--album":
        art = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(get_album_palette(art)))
    else:
        wp = sys.argv[1] if len(sys.argv) > 1 else None
        print(json.dumps(get_wallpaper_palette(wp)))
