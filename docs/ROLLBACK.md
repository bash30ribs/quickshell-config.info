# Configuration Change & Rollback Log

This file tracks all system, compositor, and shell changes applied outside or alongside this repository, with exact pre-change snapshots and step-by-step rollback instructions.

---

## 2026-12-11 — Fix `AsciiBackground.qml` & Clean Optical `hyprglass.lua` Config

### Changes Made
1. **`~/.config/quickshell/AsciiBackground.qml` & `shell.qml`**
   - Removed the misplaced directory `~/.config/quickshell/AsciiBackground.qml/` (which held `ascii` containing `import "ascii"`, causing `AsciiBackground is not a type`).
   - Created `AsciiBackground.qml` using `Item` + `Variants { model: Quickshell.screens; PanelWindow { ... } }` on `WlrLayer.Background`, `WlrKeyboardFocus.None`, `ExclusionMode.Ignore`, `mask: Region {}` (click-through), rendering the One Piece Straw Hat ASCII and animated waves cleanly across all screens.
2. **`~/.config/hypr/modules/hyprglass.lua`**
   - Updated presets (`terminal_glass`, `quickshell_glass`, `quickshell_bar_glass`) to clean optical Liquid Glass parameters (`blur_strength = 0.28`–`0.34`, positive `bevel_angle = 325.0`, `specular_angle = 330.0`, `edge_height = 8.5`–`15.0`, `edge_thickness_px = 10.0`–`18.0`, `refraction_strength = 0.72`–`0.88`, `fresnel_reflection = 0.58`–`0.68`) and excluded `quickshell-ascii-bg` so foreground glass surfaces cleanly refract the ASCII background.

### Rollback Commands
- QuickShell: `git -C ~/.config/quickshell revert HEAD`
- `hyprglass.lua`: restore the Update 3 `hyprglass.lua` block and run `hyprctl reload`.

---

## 2026-12-10 (Update 3) — Natural Apple Liquid Glass Bubble Optics (`hyprglass.lua` + QuickShell)

### Changes Made
1. **`~/.config/hypr/modules/hyprglass.lua`**
   - Activated HyprGlass's 3D convex lens shader (`HYPRGLASS_FEATURE_LENS_EDGE` via `edge_height = 8.5`–`16.0`, `edge_thickness_px = 10.0`–`20.0`), perimeter scene reflection (`fresnel_reflection = 0.55`–`0.65`), Snell's-law refraction + chromatic dispersion (`refraction_strength = 0.72`–`0.90`, `lens_distortion = 0.16`–`0.28`, `chromatic_aberration = 0.24`–`0.35`), and crystal-clear low blur (`blur_strength = 0.55`–`0.65`, `blur_iterations = 2`, `glass_opacity = 0.96`).
   - Enabled live backdrop resampling (`windows: live_resample = true, live_resample_fps = 120`; `layers: live_resample = true, force_live_resample = true, live_resample_fps = 120, manage_blur = true`) and traced alpha contour outlines (`mask_mode = "contour"`, `mask_threshold = 0.04`).
   - Removed the `quickshell-bar` exclusion and mapped `quickshell-bar` to `quickshell_bar_glass` (`mask_mode = "contour"`) so bar islands and sliding capsules render real live edge refraction.
2. **`~/.config/quickshell/components/GlassPanel.qml`, `components/GlassSelectionPill.qml`, `theme/Theme.qml`**
   - Lightened `GlassPanel.qml`'s dark overlay fill when `Appearance.hyprglassEnabled` is active (`0.06`–`0.13` clear/liquid alpha above `mask_threshold = 0.04`) and softened `Theme.qml` `glassWidgetBg` (`0.07` luminous white tint) so live HyprGlass refraction shines clearly inside each bubble.
   - Updated `GlassSelectionPill.qml` to a luminous optical glass capsule with top specular arc and lower bounce rim.

### Rollback Commands
- QuickShell files: `git -C ~/.config/quickshell checkout 808a883 -- components/GlassPanel.qml components/GlassSelectionPill.qml theme/Theme.qml`
- `hyprglass.lua`: restore the Update 2 `hyprglass.lua` block and run `hyprctl reload`.

---

## 2026-12-10 (Update 2) — Remove `hyprpm` From Autostart & Calibrate HyprGlass to Apple Liquid Glass

### Changes Made
1. **`~/.config/hypr/modules/autostart.lua`**
   - Removed `hl.exec_cmd("hyprpm reload")` completely so `hyprpm` is only loaded manually when requested.
   - **After:**
     ```lua
     -------------------
     ---- AUTOSTART ----
     -------------------

     hl.on("hyprland.start", function()
     	hl.exec_cmd("awww-daemon")
     	hl.exec_cmd("qdeck")
     end)
     ```

2. **`~/.config/hypr/modules/hyprglass.lua`**
   - Replaced out-of-range values in `terminal_glass` (`edge_thickness = 5.035`, `lens_distortion = 6.10`, `refraction_strength = 5.15`, `blur_strength = 8.0`, `blur_iterations = 9`) and tuned `terminal_glass`, `quickshell_glass`, `quickshell_bar_glass`, and global `hg.config(...)` to Apple Liquid Glass optical settings supported by `hyprnux/hyprglass`:
     - Clear crystalline blur (`blur_strength = 1.8`–`2.0`, `blur_iterations = 4`, `blur_fold = true`).
     - Perimeter refraction & subtle chromatic dispersion (`edge_thickness = 0.035`–`0.045`, `refraction_strength = 0.45`–`0.65`, `refraction_flow = 0.30`–`0.35`, `refraction_spread = 0.20`–`0.25`, `lens_distortion = 0.12`–`0.18`, `chromatic_aberration = 0.10`–`0.14`).
     - Directional inner chamfer & top-left specular highlight (`bevel_strength`, `bevel_size`, `bevel_angle = -35.0`, `bevel_tint`, `bevel_shadow`, `specular_strength`, `specular_angle = -30.0`, `fresnel_strength`, `fresnel_reflection`, `fresnel_tint`).
     - Adaptive dark/light vibrancy (`vibrancy`, `vibrancy_darkness`, `adaptive_dim`, `adaptive_boost`).
   - **Before (`lines 57–136`):**
     ```lua
		-- 1. Terminal Preset: Authentic glass with subtle chromatic aberration & edge refraction
		hg.preset("terminal_glass", {
			glass_opacity = 0.45,
			blur_strength = 8.0,
			blur_iterations = 9,
			chromatic_aberration = 0.20,
			fresnel_strength = 0.35,
			edge_thickness = 5.035,
			lens_distortion = 6.10,
			refraction_strength = 5.15,
			dark = {
				brightness = 0.90,
				contrast = 1.05,
				saturation = 0.90,
				adaptive_dim = 0.18,
			},
			light = {
				brightness = 1.08,
				contrast = 1.02,
				saturation = 0.95,
			},
		})

		-- 2. Popups & Drawer Preset: Engineered for popups, clipboard drawer, and cards
		hg.preset("quickshell_glass", {
			glass_opacity = 0.50,
			blur_strength = 2.4,
			blur_iterations = 3,
			refraction_strength = 0.05,
			chromatic_aberration = 0.05,
			lens_distortion = 0.0,
			fresnel_strength = 0.25,
			edge_thickness = 0.02,
			dark = {
				brightness = 0.88,
				contrast = 1.08,
				saturation = 0.92,
			},
			light = {
				brightness = 1.08,
				contrast = 1.02,
				saturation = 0.95,
			},
		})

		-- 3. Bar Preset: For compact 30px capsule geometry (zero distortion for razor-sharp metrics)
		hg.preset("quickshell_bar_glass", {
			glass_opacity = 0.60,
			blur_strength = 2.4,
			blur_iterations = 3,
			refraction_strength = 0.0,
			chromatic_aberration = 0.0,
			lens_distortion = 0.0,
			fresnel_strength = 0.15,
			edge_thickness = 0.015,
			dark = {
				brightness = 0.88,
				contrast = 1.05,
				saturation = 0.90,
			},
			light = {
				brightness = 1.08,
				contrast = 1.02,
				saturation = 0.95,
			},
		})

		-- Global Configuration
		hg.config({
			enabled = true,
			default_theme = "dark",
			default_preset = "terminal_glass",
			layers = {
				enabled = true,
				live_resample = false,
				mask_mode = "auto",
				mask_threshold = 0.05,
				mask_feather = 0.15,
			},
		})
     ```

### Rollback Commands
To restore `hyprpm reload -n` in `autostart.lua`:

```bash
cat <<'EOF' > "$HOME/.config/hypr/modules/autostart.lua"
-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprpm reload -n")
	hl.exec_cmd("awww-daemon")
	hl.exec_cmd("qdeck")
end)
EOF
```

To revert `hyprglass.lua`, replace lines 57–196 with the **Before** block recorded above and run `hyprctl reload`.

---

## 2026-12-10 — Remove Duplicate `hyprpm reload -n` & Startup Plugin Notification

### Problem
At OS/session startup, two separate paths invoked `hyprpm reload -n` (`--notify`):
1. `~/.config/hypr/modules/autostart.lua` ran `hl.exec_cmd("hyprpm reload -n")`.
2. `~/.local/bin/qdeck` synchronously ran `hyprpm reload -n` right before starting `qs -d` (QuickShell).

This triggered a `[hyprpm] Loaded plugins` desktop notification on every startup (for the installed `HyprGlass` plugin repository, even while `hyprglass` is disabled) and added synchronous `hyprpm` overhead in the QuickShell startup path.

### Changes Made
1. **`~/.config/hypr/modules/autostart.lua`**
   - Removed the `-n` flag so enabled Hyprland plugins still reload silently at login without triggering the `[hyprpm] Loaded plugins` toast.
   - **Before:**
     ```lua
     -------------------
     ---- AUTOSTART ----
     -------------------

     hl.on("hyprland.start", function()
     	hl.exec_cmd("hyprpm reload -n")
     	hl.exec_cmd("awww-daemon")
     	hl.exec_cmd("qdeck")
     end)
     ```
   - **After:**
     ```lua
     -------------------
     ---- AUTOSTART ----
     -------------------

     hl.on("hyprland.start", function()
     	hl.exec_cmd("hyprpm reload")
     	hl.exec_cmd("awww-daemon")
     	hl.exec_cmd("qdeck")
     end)
     ```

2. **`~/.local/bin/qdeck`**
   - Removed step `# 3.5` (`hyprpm reload -n >/dev/null 2>&1 || true`) between starting PipeWire (step 3) and syncing helper scripts / launching `qs -d` (steps 4–5).
   - **Before (lines 225–228):**
     ```bash
     # 3.5 Ensure Hyprland plugins (including HyprGlass) are loaded
     if command -v hyprpm >/dev/null 2>&1; then
       hyprpm reload -n >/dev/null 2>&1 || true
     fi
     ```
   - **After:** Block removed so `qdeck` proceeds directly from PipeWire check to helper sync and `qs -d`.

### Rollback Commands
To revert both startup changes:

```bash
cat <<'EOF' > "$HOME/.config/hypr/modules/autostart.lua"
-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprpm reload -n")
	hl.exec_cmd("awww-daemon")
	hl.exec_cmd("qdeck")
end)
EOF
```

And restore the `hyprpm reload -n` block in `~/.local/bin/qdeck` right before `# 4. Sync helper scripts into ~/.local/bin`:

```bash
python3 - <<'PY'
from pathlib import Path
p = Path.home() / ".local/bin/qdeck"
text = p.read_text(encoding="utf-8")
anchor = "# 4. Sync helper scripts into ~/.local/bin"
insert = """# 3.5 Ensure Hyprland plugins (including HyprGlass) are loaded
if command -v hyprpm >/dev/null 2>&1; then
  hyprpm reload -n >/dev/null 2>&1 || true
fi

"""
if insert not in text:
    p.write_text(text.replace(anchor, insert + anchor, 1), encoding="utf-8")
PY
```

---

## 2026-12-09 — Fix Unintended Active Window Closes From `Strain` (`8d7382f`)

### Problem
Running `pytest` in `Strain` (and calling `close_window_or_app` / `terminate_process` on missing PIDs) invoked `hyprctl dispatch hl.dsp.window.close("pid:...")` with a bare string instead of a Hyprland Lua table `{ window = ... }`, causing Hyprland to close whichever active window was currently focused.

### Changes Made (Repo: `bash30ribs/strain`, Commit `8d7382f`)
- **`src/strain/laptop.py`**:
  - Added `_close_hypr_address` using Lua table syntax `hl.dsp.window.close({ window = "address:..." })`.
  - Updated `close_window_or_app` and `terminate_process` to verify owning window addresses in `_hypr_clients()` before dispatching `closewindow`, never dispatching on missing addresses or headless PIDs.
- **`tests/test_laptop_and_cipher_bridge.py`**:
  - Isolated `test_laptop_process_guards_and_launcher` and `test_window_close_and_quick_controls_api` with mocks for `_hypr_clients` / `_hypr_dispatch`.
  - Added `test_close_window_lua_table_syntax_and_no_stray_pid_dispatch`.

### Rollback Commands
In the `Strain` repository directory:

```bash
git revert 8d7382f
# Or inspect exact diff:
git show 8d7382f
```
