#!/usr/bin/env python3
"""Backend helper for QuickShell's Win+Shift+S Liquid Glass Snipping Tool."""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any

from PIL import Image


APP_NAME = "QDeck Screenshot"


def runtime_dir() -> Path:
    base = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
    p = Path(base) / "qdeck-snip"
    p.mkdir(parents=True, exist_ok=True)
    return p


def resolve_screenshot_dir() -> Path:
    env_dir = os.environ.get("XDG_SCREENSHOTS_DIR")
    if env_dir:
        return Path(env_dir).expanduser()
    for candidate in (
        Path.home() / "Pictures" / "Screenshot",
        Path.home() / "Pictures" / "Screenshots",
    ):
        if candidate.is_dir():
            return candidate
    user_dirs = Path(os.environ.get("XDG_CONFIG_HOME") or (Path.home() / ".config")) / "user-dirs.dirs"
    if user_dirs.is_file():
        for line in user_dirs.read_text(encoding="utf-8", errors="ignore").splitlines():
            line = line.strip()
            if line.startswith("XDG_SCREENSHOTS_DIR="):
                val = line.split("=", 1)[1].strip().strip('"').replace("$HOME", str(Path.home()))
                if val:
                    return Path(val)
            if line.startswith("XDG_PICTURES_DIR="):
                pics = line.split("=", 1)[1].strip().strip('"').replace("$HOME", str(Path.home()))
                if pics:
                    pic_target = Path(pics) / "Screenshot"
                    # Remember fallback only if nothing matched yet
                    fallback = pic_target
                    return fallback
    return Path.home() / "Pictures" / "Screenshot"


def run_json(cmd: list[str]) -> Any:
    res = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if res.returncode != 0 or not res.stdout.strip():
        return None
    try:
        return json.loads(res.stdout)
    except json.JSONDecodeError:
        return None


def prune_stale_files(directory: Path, max_age_sec: int = 120) -> None:
    now = time.time()
    for item in directory.glob("snip-*"):
        try:
            if item.is_file() and (now - item.stat().st_mtime) > max_age_sec:
                item.unlink(missing_ok=True)
        except OSError:
            pass


def wl_copy_bytes(data: bytes, mime: str) -> bool:
    try:
        subprocess.run(
            ["wl-copy", "--type", mime],
            input=data,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        return True
    except (subprocess.SubprocessError, FileNotFoundError):
        return False


def wl_copy_text(text: str) -> bool:
    try:
        subprocess.run(
            ["wl-copy"],
            input=text.encode("utf-8"),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        return True
    except (subprocess.SubprocessError, FileNotFoundError):
        return False


def send_notify(title: str, body: str, icon: str = "camera-photo") -> None:
    try:
        subprocess.run(
            ["notify-send", "-a", APP_NAME, "-i", icon, title, body],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    except FileNotFoundError:
        pass


def get_focused_monitor() -> dict[str, Any] | None:
    monitors = run_json(["hyprctl", "monitors", "-j"])
    if not isinstance(monitors, list) or not monitors:
        return None
    for m in monitors:
        if m.get("focused"):
            return m
    return monitors[0]


def get_visible_windows(mon: dict[str, Any]) -> list[dict[str, Any]]:
    clients = run_json(["hyprctl", "clients", "-j"])
    if not isinstance(clients, list):
        return []

    active_ws_id = (mon.get("activeWorkspace") or {}).get("id")
    special_ws_id = (mon.get("specialWorkspace") or {}).get("id")
    mon_x = float(mon.get("x", 0))
    mon_y = float(mon.get("y", 0))
    mon_w = float(mon.get("width", 1920)) / max(float(mon.get("scale", 1) or 1), 0.1)
    mon_h = float(mon.get("height", 1200)) / max(float(mon.get("scale", 1) or 1), 0.1)

    floating: list[dict[str, Any]] = []
    tiled: list[dict[str, Any]] = []

    for c in clients:
        if not c.get("mapped") or c.get("hidden"):
            continue
        ws_id = (c.get("workspace") or {}).get("id")
        if special_ws_id not in (None, 0, ""):
            if ws_id != special_ws_id and ws_id != active_ws_id:
                continue
        elif ws_id != active_ws_id:
            continue

        at = c.get("at") or [0, 0]
        sz = c.get("size") or [0, 0]
        wx, wy = float(at[0]) - mon_x, float(at[1]) - mon_y
        ww, wh = float(sz[0]), float(sz[1])

        x0 = max(0.0, wx)
        y0 = max(0.0, wy)
        x1 = min(mon_w, wx + ww)
        y1 = min(mon_h, wy + wh)
        cw = x1 - x0
        ch = y1 - y0
        if cw < 12 or ch < 12:
            continue

        entry = {
            "x": round(x0),
            "y": round(y0),
            "w": round(cw),
            "h": round(ch),
            "title": str(c.get("title") or c.get("class") or "Window")[:48],
            "cls": str(c.get("class") or ""),
            "floating": bool(c.get("floating", False)),
        }
        if entry["floating"]:
            floating.append(entry)
        else:
            tiled.append(entry)

    return floating + tiled


def cmd_prepare(args: argparse.Namespace) -> int:
    rt = runtime_dir()
    prune_stale_files(rt)

    mon = get_focused_monitor()
    if not mon:
        print(json.dumps({"ok": False, "error": "No Hyprland monitor found"}))
        return 1

    mon_name = str(mon.get("name") or "")
    scale = float(mon.get("scale", 1.0) or 1.0)
    logical_w = round(float(mon.get("width", 1920)) / scale)
    logical_h = round(float(mon.get("height", 1200)) / scale)

    backdrop_path = rt / f"snip-backdrop-{os.getpid()}-{int(time.time() * 1000)}.png"
    grim_cmd = ["grim"]
    if args.cursor:
        grim_cmd.append("-c")
    if mon_name:
        grim_cmd.extend(["-o", mon_name])
    grim_cmd.append(str(backdrop_path))

    res = subprocess.run(grim_cmd, capture_output=True, text=True, check=False)
    if res.returncode != 0 or not backdrop_path.is_file():
        print(json.dumps({"ok": False, "error": res.stderr.strip() or "grim failed"}))
        return 1

    windows = get_visible_windows(mon)
    print(
        json.dumps(
            {
                "ok": True,
                "backdrop": str(backdrop_path),
                "monitor": mon_name,
                "monWidth": logical_w,
                "monHeight": logical_h,
                "scale": scale,
                "windows": windows,
            }
        )
    )
    return 0


def unique_target_path(directory: Path) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    ts = datetime.now().strftime("%Y%m%d-%H%M%S")
    base = directory / f"screenshot-{ts}.png"
    if not base.exists():
        return base
    for idx in range(1, 100):
        cand = directory / f"screenshot-{ts}-{idx}.png"
        if not cand.exists():
            return cand
    return directory / f"screenshot-{ts}-{int(time.time() * 1000)}.png"


def cmd_finish(args: argparse.Namespace) -> int:
    backdrop = Path(args.backdrop)
    if not backdrop.is_file():
        send_notify(f"{APP_NAME} Error", "Captured backdrop missing.", "dialog-error")
        return 1

    try:
        with Image.open(backdrop) as img:
            sx = img.width / max(float(args.mon_w), 1.0)
            sy = img.height / max(float(args.mon_h), 1.0)
            left = max(0, min(img.width - 4, round(args.x * sx)))
            top = max(0, min(img.height - 4, round(args.y * sy)))
            right = max(left + 4, min(img.width, round((args.x + args.w) * sx)))
            bottom = max(top + 4, min(img.height, round((args.y + args.h) * sy)))
            cropped = img.crop((left, top, right, bottom))

            action = args.action
            mode_label = args.mode or "region"

            if action == "ocr":
                ocr_tmp = runtime_dir() / f"snip-ocr-{os.getpid()}.png"
                cropped.save(ocr_tmp, format="PNG")
                try:
                    res = subprocess.run(
                        ["tesseract", str(ocr_tmp), "stdout", "--psm", "6"],
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                finally:
                    ocr_tmp.unlink(missing_ok=True)

                extracted = (res.stdout or "").strip()
                if extracted:
                    wl_copy_text(extracted)
                    preview = " ".join(extracted.split())
                    if len(preview) > 120:
                        preview = preview[:117] + "..."
                    send_notify("Text Copied (OCR)", preview, "edit-copy")
                else:
                    send_notify("OCR Complete", "No readable text found in selection.", "dialog-information")
                return 0

            if action == "copy":
                clip_tmp = runtime_dir() / f"snip-clip-{os.getpid()}-{int(time.time() * 1000)}.png"
                cropped.save(clip_tmp, format="PNG")
                png_bytes = clip_tmp.read_bytes()
                wl_copy_bytes(png_bytes, "image/png")
                send_notify("Screenshot Copied", f"Captured {mode_label} directly to clipboard", str(clip_tmp))
                # Leave clip_tmp briefly for notification preview, cleaned on next prepare or idle timer
                subprocess.Popen(
                    ["sh", "-c", "sleep 5 && rm -f \"$1\"", "sh", str(clip_tmp)],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
                return 0

            target = unique_target_path(resolve_screenshot_dir())
            cropped.save(target, format="PNG")
            wl_copy_bytes(target.read_bytes(), "image/png")

            if action == "annotate":
                subprocess.Popen(
                    ["swappy", "-f", str(target), "-o", str(target)],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
                return 0

            send_notify(
                "Screenshot Saved",
                f"Mode: {mode_label}\nSaved to {target.name}\nCopied to clipboard",
                str(target),
            )
            print(str(target))
            return 0
    finally:
        if not args.keep_backdrop:
            backdrop.unlink(missing_ok=True)


def cmd_cleanup(args: argparse.Namespace) -> int:
    if args.backdrop:
        Path(args.backdrop).unlink(missing_ok=True)
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="QDeck Snipping Tool backend")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_prep = sub.add_parser("prepare")
    p_prep.add_argument("--cursor", action="store_true")

    p_fin = sub.add_parser("finish")
    p_fin.add_argument("--backdrop", required=True)
    p_fin.add_argument("--x", type=float, required=True)
    p_fin.add_argument("--y", type=float, required=True)
    p_fin.add_argument("--w", type=float, required=True)
    p_fin.add_argument("--h", type=float, required=True)
    p_fin.add_argument("--mon-w", type=float, required=True)
    p_fin.add_argument("--mon-h", type=float, required=True)
    p_fin.add_argument("--mode", default="region")
    p_fin.add_argument("--action", default="save_copy", choices=("save_copy", "copy", "annotate", "ocr"))
    p_fin.add_argument("--keep-backdrop", action="store_true")

    p_clean = sub.add_parser("cleanup")
    p_clean.add_argument("--backdrop", default="")
    return parser


def main() -> int:
    args = build_parser().parse_args()
    if args.cmd == "prepare":
        return cmd_prepare(args)
    if args.cmd == "finish":
        return cmd_finish(args)
    if args.cmd == "cleanup":
        return cmd_cleanup(args)
    return 1


if __name__ == "__main__":
    sys.exit(main())
