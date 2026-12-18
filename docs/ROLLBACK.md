# Configuration Change & Rollback Log

This file tracks all system, compositor, and shell changes applied outside or alongside this repository, with exact pre-change snapshots and step-by-step rollback instructions.

---

## 2026-12-14 (Update 19) — Restore 100% Native Font Sharpness Without MultiEffect Blur

### Changes Made
1. **`~/.config/quickshell/components/LyricProgressText.qml`**
   - Replaced the offscreen `MultiEffect` FBO mask with three disjoint native `Text` slices (`Theme.accent` -> `luminousPoster` -> crisp `unplayedColor`), preserving full native subpixel font sharpness on every character while still progressively sweeping Theme and Poster colors across bar and popup titles.
2. **`~/.config/quickshell/components/BarButton.qml`** & **`widgets/BatteryWidget.qml`**
   - Removed the `MultiEffect` glyph mask layers so hovered/active bar text and icons animate smoothly using crisp native `Text` color transitions without FBO thickening.

### Rollback Commands
- `git -C ~/.config/quickshell checkout e4326cb -- components/LyricProgressText.qml components/BarButton.qml widgets/BatteryWidget.qml`

---

## 2026-12-14 (Update 18) — Feathered Inside-Glyph Title Sweep on Bar & Media Popup

### Changes Made
1. **`~/.config/quickshell/components/LyricProgressText.qml`**
   - Unified the unplayed + played layers under a single `baseMeasure` glyph mask with an `8px` soft horizontal feather at `splitX` and stronger Theme blend on monochrome covers (`sat < 0.18`), eliminating harsh mid-letter cuts while keeping every pixel strictly inside glyph outlines.
2. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Applied the refined `LyricProgressText` sweep to the popup track title synced cleanly with live playback and scrubber dragging.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 62ff851 -- components/LyricProgressText.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-14 (Update 17) — Strictly Inside-Glyph Specular Shine Across Bar Items

### Changes Made
1. **`~/.config/quickshell/components/LyricProgressText.qml`**
   - Replaced separate stacked `baseText` + overlay + `MultiEffect` blur with a single `glyphMask`-clipped stack (`unplayedColor` + horizontal Theme/Poster sweep + subtle top-crest inner sheen), ensuring zero subpixel edge doubling or color spilling outside letter outlines.
2. **`~/.config/quickshell/components/BarButton.qml`** & **`widgets/BatteryWidget.qml`**
   - Removed the `12px` outer `MultiEffect` blur halos (`glowGrid` / battery `Row`) and replaced them with `MultiEffect` `maskEnabled` vertical specular `Theme.accent` fills strictly masked to the exact icon & text outlines on hover or popup open.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 1978555 -- components/LyricProgressText.qml components/BarButton.qml widgets/BatteryWidget.qml`

---

## 2026-12-14 (Update 16) — Minimalist Crisp Song Title Coloring (Reduced Glow)

### Changes Made
1. **`~/.config/quickshell/components/LyricProgressText.qml`** & **`widgets/NowBarPill.qml`**
   - Aligned `glyphMask` and `baseText` bounding boxes identically (`anchors.fill: parent`, `verticalAlignment: Text.AlignVCenter`) to eliminate vertical mask stretch/doubling, and set `glowStrength: 0` so only the crisp song letters fill cleanly with the Theme + Poster gradient.
2. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Restored the popup track title to plain crisp `Theme.bright_foreground` `Text`, keeping the minimalist Theme + Poster color accent on the scrubber bar.

### Rollback Commands
- `git -C ~/.config/quickshell checkout b7823ea -- components/LyricProgressText.qml widgets/NowBarPill.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-14 (Update 15) — Progressive Theme & Poster Color Sweep Across Song Title

### Changes Made
1. **`~/.config/quickshell/components/LyricProgressText.qml`** (New Reusable Component)
   - Implemented a smooth `500ms Linear` progressive lyric-style color sweep across song titles (`0.08..1.0` active range so front letters lead from track start and fill progressively as the track plays), snapping cleanly on seeks or track changes.
   - Blends `Theme.accent` into the extracted thumbnail/poster accent (`mediaAccent` / `albumAccent` with luminance lift on dark posters) as a crisp horizontal gradient masked to the exact glyph shapes, paired with a soft progressive glyph aura when playing.
2. **`~/.config/quickshell/widgets/NowBarPill.qml`** & **`widgets/MediaIslandPopup.qml`**
   - Wired `LyricProgressText` into both the top-bar song title (replacing the redundant bottom underline hairline) and the Media Island popup title + scrubber fill.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 99d7fb3 -- widgets/NowBarPill.qml widgets/MediaIslandPopup.qml && rm -f ~/.config/quickshell/components/LyricProgressText.qml`

---

## 2026-12-13 (Update 14) — Fast Snappy Bar Popup Transitions & Instant Wi-Fi List Loading

### Changes Made
1. **`~/.config/quickshell/theme/Appearance.qml`**, **`components/PopupCard.qml`**, **`widgets/MediaIslandPopup.qml`**, & **`widgets/NowBarPill.qml`**
   - Removed the `18ms` startup pause and slowed animations; updated popups to `150ms OutCubic` open / `110ms OutCubic` close with `-10px -> 0` slide and `0.985 -> 1.0` scale.
   - Reduced neighbor hover dwell cleanly (`25ms` when switching within `450ms` of `Appearance.lastBarPopupAt`, `80ms` from idle) and made `closeOtherBarPopups` clear the previous popup immediately (`animProgress = 0`) so dragging right-to-left never ghosts or lags two overlapping surfaces.
2. **`~/.config/quickshell/services/NetworkService.qml`**, **`widgets/NetworkWidget.qml`**, & **`widgets/BluetoothWidget.qml`**
   - Split Wi-Fi scanning into an instant cached read (`nmcli dev wifi list --rescan no`, ~33ms) run at startup + on `nmcli monitor` changes + on open, and a throttled non-blocking `rescanProc` (`12s`) in the background so connected Wi-Fi and available networks display instantaneously without clearing cached entries.
   - Fixed the `menuOpen` ordering race in `NetworkWidget` / `NetworkService` so `--verbose` details (`localIp`, `gateway`, rates) refresh immediately instead of waiting for the 2.5s poll timer; throttled automatic Bluetooth scans on rapid hover (`10s`).

### Rollback Commands
- `git -C ~/.config/quickshell checkout 77c8777 -- theme/Appearance.qml components/PopupCard.qml widgets/MediaIslandPopup.qml widgets/NowBarPill.qml services/NetworkService.qml widgets/NetworkWidget.qml widgets/BluetoothWidget.qml`

---

## 2026-12-13 (Update 13) — Borderless Bar Widgets, Glyph Glow & Smooth 1.3s Hover Popups

### Changes Made
1. **`~/.config/quickshell/components/BarButton.qml`**, **`widgets/BatteryWidget.qml`**, **`widgets/ClockWidget.qml`**, & **`widgets/WorkspacesWidget.qml`**
   - Removed background hover/active highlight boxes and borders on all bar items (`color: "transparent"`, `border.width: 0`, constant `Font.Medium` weight), replacing them with pure glyph/text `MultiEffect` `Theme.accent` luminescence when active or hovered.
   - Exposed `isHovered` on `BarButton`, `batButton`, and `verticalClockButton`.
2. **`~/.config/quickshell/components/PopupCard.qml`**, **`theme/Appearance.qml`**, & **`widgets/MediaIslandPopup.qml`**
   - Added centralized `hoverOpenTimer` (`75ms`) and `hoverCloseTimer` (`1300ms` after cursor leaves anchor & card) with click-through `Region` masking while hovered open and mutual exclusion (`Appearance.closeOtherBarPopups`).
   - Unified all bar popups to the smooth slide-down reveal (`18ms` buffer sync pause + `360ms OutQuart` open / `280ms InOutCubic` close, `-20px -> 0`, `0.96 -> 1.0` scale, `1:1` opacity).
3. **`~/.config/quickshell/widgets/{Audio,Bluetooth,Monitor,Network,ControlCenter}Widget.qml`**
   - Triggered service refresh/scan on `onOpenChanged` when opened via hover; added `preventAutoClose` while entering a Wi-Fi password or QR view in `NetworkWidget`.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 69f6547 -- theme/Appearance.qml components/BarButton.qml components/PopupCard.qml widgets/BatteryWidget.qml widgets/ClockWidget.qml widgets/WorkspacesWidget.qml widgets/AudioWidget.qml widgets/BluetoothWidget.qml widgets/MonitorWidget.qml widgets/NetworkWidget.qml widgets/ControlCenterWidget.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-13 (Update 12) — Text-Only Playing Glow in Bar & Control Center-Matched Borderless Media Popup

### Changes Made
1. **`~/.config/quickshell/widgets/NowBarPill.qml`**
   - Kept the bar container 100% transparent (`color: "transparent"`, `border.width: 0`, `scale: 1`) at rest, on hover, and when open — eliminating every background/hover box highlight.
   - Added a glyph-only `MultiEffect` blurred `Theme.accent` glow behind the song title when playing, fading out cleanly to plain normal bar text (`Theme.foreground`) when paused.
2. **`~/.config/quickshell/theme/Appearance.qml` & `widgets/MediaIslandPopup.qml`**
   - Aligned `MediaIslandPopup` to Control Center proportions (`356x132`, `16px` radius, `Appearance.popupPadding` = `12px`, `Theme.accent`), removed bordered album/badge boxes, removed bordered/glowing boxes behind `Prev`, `Play/Pause`, and `Next` (bare crisp icons only), and tuned the slide-down reveal (`-20px -> 0`).

### Rollback Commands
- `git -C ~/.config/quickshell checkout 5100bd3 -- theme/Appearance.qml widgets/NowBarPill.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-13 (Update 11) — Smooth Hover Open/Close Animation on Media Island & Bar Pill

### Changes Made
1. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Replaced abrupt early-spike fade (`animProgress * 1.45` + `280ms OutQuint`) with a `16-18ms` buffer-map sync pause followed by `360ms OutQuart` open / `280ms InOutCubic` close driving true `0 -> 1` opacity, `0.92 -> 1.0` scale, `-14px -> 0` subpixel slide, and `0.14..1.0` staggered inner content reveal.
   - Deferred `hoverOpened = false` cleanup until `closeAnim` reaches `animProgress <= 0.001` so the hover mask never resets mid-fade.
2. **`~/.config/quickshell/widgets/NowBarPill.qml`**
   - Added `hoverOpenTimer` (`75ms` hover intent settle), removed dynamic `Font.Medium -> Font.Bold` weight toggling on open (eliminating text width jump), and eased bar pill/title color transitions (`240ms OutCubic`).

### Rollback Commands
- `git -C ~/.config/quickshell checkout 237c409 -- widgets/MediaIslandPopup.qml widgets/NowBarPill.qml`

---

## 2026-12-13 (Update 10) — Borderless Bar Song Title & 1.3s Hover Media Island Popup

### Changes Made
1. **`~/.config/quickshell/widgets/NowBarPill.qml`**
   - Removed the outer box border, opaque dark gradient backdrop, and top specular line so the song blends seamlessly into the top bar like a native `BarButton`.
   - Removed inline artist text and inline hover transport expansion so only the album icon, song title, and subtle bottom progress hairline display in the bar.
   - Added automatic hover-to-open for `MediaIslandPopup`, keeping it open while hovered on the pill or popup and auto-closing `1.3s` after the cursor leaves.
2. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Exposed `popupHovered` via `HoverHandler`, added `hoverOpened` state so hover previews remain click-through outside `cardRect` without stealing focus.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 0f3a528 -- widgets/NowBarPill.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-13 (Update 9) — Redesign Media Island Popup & Soften Ongoing Song Animations

### Changes Made
1. **`~/.config/quickshell/theme/Appearance.qml`**
   - Adjusted `mediaIslandWidth` (`364` -> `416`), `mediaIslandHeight` (`142` -> `152`), and `mediaIslandRadius` (`22` -> `24`) for fuller track titles and balanced proportions.
2. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Removed the `MultiEffect` background blur pass + dark `0.9` backing that caused rectangular corner bleed and frame stutter during open/close; replaced with a lightweight rounded ambient tint over `GlassPanel` (`HyprGlass` contour glass).
   - Moved the source player badge (adding `lastwave`) to a corner pip on the `116x116` album art so the song title gets full width; removed `"90 BPM"`, upgraded the seek groove to an expanding capsule scrubber with linear `500ms` continuous interpolation, and styled sculpted frosted transport buttons.
   - Replaced bouncy `OutBack` + integer-rounded `Translate` with `OutQuint` (`280ms`) + subpixel-smooth `Translate` (`0.94..1.0` scale).
3. **`~/.config/quickshell/widgets/NowBarPill.qml`**
   - Replaced raw high-frequency audio `beatBoost` bindings (which restarted `ColorAnimation` and rebuilt gradients) with a `SmoothedAnimation`-damped envelope driving static GPU opacity on the aura layer.
   - Changed progress hairline width animation to continuous `500ms Linear` matching `MediaController`'s poll interval, softened rim borders, and stopped `pillBg.scale` from fighting hover `implicitWidth` transitions.

### Rollback Commands
- `git -C ~/.config/quickshell checkout a31d59a -- theme/Appearance.qml widgets/MediaIslandPopup.qml widgets/NowBarPill.qml`

---

## 2026-12-12 (Update 8) — Remove Visualizer Wave from Now Playing Pill & Media Island

### Changes Made
1. **`~/.config/quickshell/widgets/NowBarPill.qml` & `widgets/MediaIslandPopup.qml`**
   - Removed the `VibingKittyWave` audio wave strip from both the top-bar Now Playing capsule and the expanded `MediaIslandPopup`, tightened `NowBarPill` horizontal/vertical sizing accordingly, and centered the transport controls inside `MediaIslandPopup`.
2. **`~/.config/quickshell/components/VibingKittyWave.qml`**
   - Removed unused `VibingKittyWave.qml`.

### Rollback Commands
- `git -C ~/.config/quickshell checkout 9e492bd -- widgets/NowBarPill.qml widgets/MediaIslandPopup.qml components/VibingKittyWave.qml`

---

## 2026-12-12 (Update 7) — Remove Kitten Graphic from Now Playing Visualizer

### Changes Made
1. **`~/.config/quickshell/components/VibingKittyWave.qml`**
   - Removed the `kittyHeadCanvas`, bopping paw rectangles, radial halo, and floating `♪` glyph tied to the kitten graphic while keeping both dual `GlassWaveRibbon` audio-reactive wave layers and expanding pill right margin cleanly (`14` -> `2`).

### Rollback Commands
- `git -C ~/.config/quickshell checkout 6112915 -- components/VibingKittyWave.qml`

---

## 2026-12-12 (Update 6) — Remove ActiveWindowPill & Overhaul Now Playing Capsule + Media Island

### Changes Made
1. **`~/.config/quickshell/widgets/ActiveWindowPill.qml` & `bar/Bar.qml`**
   - Removed `ActiveWindowPill.qml` and its `<ActiveWindowPill />` slot from `bar/Bar.qml`.
2. **`~/.config/quickshell/widgets/NowBarPill.qml`**
   - Reshaped into a `24px`-tall Apple squircle (`radius: 9`) nested cleanly inside the `30px` bar with `3px` vertical breathing room, audio-reactive border/aura boost (`beatBoost`), tight dynamic width (eliminating empty black gap), and hover-expanding micro transport controls (`Prev · Play/Pause · Next`).
3. **`~/.config/quickshell/widgets/MediaIslandPopup.qml`**
   - Added a `MultiEffect`-blurred album artwork backdrop (`blur: 0.92`, `blurMax: 56`, `opacity: 0.28`) masked to the card radius plus a bass-reactive outer halo around the album artwork.

### Rollback Commands
- `git -C ~/.config/quickshell checkout a3aa96a -- widgets/ActiveWindowPill.qml bar/Bar.qml widgets/NowBarPill.qml widgets/MediaIslandPopup.qml`

---

## 2026-12-12 (Update 5) — ActiveWindowPill, Bar Audio Rim Shimmer & Live CPU Sparkline

### Changes Made
1. **`~/.config/quickshell/widgets/ActiveWindowPill.qml` & `bar/Bar.qml`**
   - Created compact `ActiveWindowPill.qml` (~4 KB) bound directly to `Hyprland.activeToplevel` and `DesktopEntries`, displaying the live focused app icon and name in the top bar with spring pulse on app switch (left-click toggles launcher, right-click toggles floating).
   - Added a `2px` audio-reactive rim shimmer (`barAudioRim`) on `Bar.qml` driven by real `audioSync.bass`/`audioSync.beat` and `mediaController.albumAccent` whenever media is actively playing.
2. **`~/.config/quickshell/services/HardwareService.qml` & `widgets/ControlCenterWidget.qml`**
   - Added real-time 24-sample `/proc/stat` `cpuHistory` buffer in `HardwareService.qml` and rendered a live `36px` filled `Canvas` sparkline curve inside `ControlCenterWidget.qml`.

### Rollback Commands
- `git -C ~/.config/quickshell revert <commit>` (or remove `widgets/ActiveWindowPill.qml` and restore `bar/Bar.qml`, `services/HardwareService.qml`, `widgets/ControlCenterWidget.qml`).

---

## 2026-12-12 (Update 4) — Keep Awake (`IdleInhibitor`), `Super + V` Clipboard Bind, Snip Tile & Notification History

### Changes Made
1. **`~/.config/quickshell/services/PowerService.qml` & `bar/Bar.qml`**
   - Added `keepAwake` state, `toggleKeepAwake()`, and `keepawake` IPC (`toggle`, `state`) to `PowerService.qml`, wired to Wayland `IdleInhibitor` in `bar/Bar.qml` to prevent idle sleep/lock when active.
2. **`~/.config/quickshell/widgets/ControlCenterWidget.qml`**
   - Refactored the DND/Blur toggle row into reusable `QuickControlChip` tiles in a 2×2 grid (`DND On / Alerts`, `Blur On / Off`, `Keep Awake`, `Snip Screen`), reducing file line count while adding Keep Awake and 1-click Snipping Tool access.
3. **`~/.config/quickshell/notifications/Notifications.qml`**
   - Added bounded in-memory notification history (`maxHistoryItems = 12`, zero disk growth) with `notifications` IPC methods `history()` and `clearHistory()`.
4. **`~/.config/hypr/keybinds/utility.lua`**
   - Bound `SUPER + V` to `"qs ipc call clipboard toggle"` for keyboard access to the Clipboard & Screenshot drawer.

### Rollback Commands
- `utility.lua`: remove `hl.bind("SUPER + V", ...)` and run `hyprctl reload`.
- QuickShell: `git -C ~/.config/quickshell revert <commit>`.

---

## 2026-12-12 (Update 3) — PowerMenu Two-Key Chords (`lk`, `lo`, `rt`, `po`)

### Changes Made
1. **`~/.config/quickshell/powermenu/PowerMenu.qml`**
   - Added two-key chord handling (`powerKeyBuffer`, `powerChordTimer` 900ms, `handlePowerChordKey`) inside the Power Menu view (`currentView === "power"`):
     - `lk` -> Lock screen (`actions[0].exec()`)
     - `lo` -> Log Out (`actions[1].exec()`)
     - `rt` -> Restart (`actions[2].exec()`)
     - `po` -> Power Off (`actions[3].exec()`)
   - Removed `Qt.Key_L` from moving `powerIndex` right in `power` view so `lk` and `lo` work cleanly (arrow keys `Left`/`Right`, `H`, `1`–`4`, and `Enter`/`Space` still work, and Theme/Wallpaper `L` navigation is unchanged).

### Rollback Commands
- `git -C ~/.config/quickshell revert <commit>` (or restore `powermenu/PowerMenu.qml` from commit `92b1a8c`).

---

## 2026-12-12 (Update 2) — Direct Print Screen + Liquid Glass Snipping Tool (`Win + Shift + S`)

### Changes Made
1. **`~/.config/hypr/keybinds/utility.lua`**
   - Changed `PRINT` from `"qdeck screenshot region"` (interactive crop) to `"qdeck screenshot output"` so Print Screen immediately saves and copies a full-screen screenshot without launching a cropping overlay.
   - Added `SUPER + SHIFT + S` bound to `"qs ipc call snipping toggle"` to open the Windows 11-inspired Liquid Glass Snipping Tool.
   - **Before:**
     ```lua
     hl.bind("PRINT", hl.dsp.exec_cmd("qdeck screenshot region"))
     hl.bind("ALT + PRINT", hl.dsp.exec_cmd("qdeck screenshot window"))
     hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("qdeck screenshot clipboard region"))
     ```
   - **After:**
     ```lua
     hl.bind("PRINT", hl.dsp.exec_cmd("qdeck screenshot output"))
     hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs ipc call snipping toggle"))
     hl.bind("ALT + PRINT", hl.dsp.exec_cmd("qdeck screenshot window"))
     hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("qdeck screenshot clipboard region"))
     ```
2. **`~/.config/quickshell/src/qdeck-snip.py`, `snipping/SnippingOverlay.qml`, & `shell.qml`**
   - Created `src/qdeck-snip.py` (`prepare`, `finish`, `cleanup`) and `snipping/SnippingOverlay.qml`, and registered `SnippingOverlay { id: snippingOverlay }` in `shell.qml`.
   - Provides frozen-frame selection, `Rect` / `Window` / `Full` capture modes, `Now` / `3s` / `5s` capture delay, cursor toggle, and post-capture actions (`Save`, `Copy`, `Edit` via `swappy`, `OCR` via `tesseract`).
3. **`~/.config/hypr/modules/hyprglass.lua`**
   - Excluded `"quickshell-snipping"` from HyprGlass layer processing so the frozen snipping canvas stays crisp without double-glassing.

### Rollback Commands
- `utility.lua`: change `PRINT` back to `"qdeck screenshot region"` and remove the `SUPER + SHIFT + S` binding, then run `hyprctl reload`.
- `hyprglass.lua`: remove the two `hg.layer("quickshell-snipping", { exclude = true })` lines and run `hyprctl reload`.
- QuickShell: remove `snipping/` & `src/qdeck-snip.py` and revert `shell.qml` import/instantiation.

---

## 2026-12-12 — Disable Kitty Live-Resize Cell Overlay (`108 by 48 cells`)

### Changes Made
1. **`~/.config/kitty/kitty.conf`**
   - Added `resize_debounce_time 0 0` under `# Window` (replacing Kitty's `0.1 0.5` default) so opening, closing, or tiling multiple terminals at once redraws immediately instead of pausing in live-resize mode and flashing the `"%u by %u cells"` overlay inside Kitty windows.
   - **Before:** `resize_debounce_time` omitted (Kitty default `0.1 0.5`).
   - **After:** `resize_debounce_time 0 0`.

### Rollback Commands
- Remove `resize_debounce_time 0 0` from `~/.config/kitty/kitty.conf` and run `pkill -USR1 kitty`.

---

## 2026-12-11 (Update 2) — Crisp Optical Studio Glass (`hyprglass.lua`, `looknfeel.lua`, `kitty.conf`)

### Changes Made
1. **`~/.config/hypr/modules/hyprglass.lua`**
   - Replaced the 5-slider builder (`GLASS = { frost = 0.30, bubble = 0.60, rim_shine = 0.78, prism = 0.35, smoke = 0.32 }`) with explicit Crisp Optical Studio Glass presets:
     - `terminal_glass`: flat center (`refraction_spread = 0.0`, `lens_distortion = 0.04`), narrow machined lens rim (`edge_thickness_px = 14.0`, `edge_height = 24.0`, `bevel_size = 3.0`, `bevel_angle = 315.0`, `bevel_shadow = 0.38`), occlusion frost (`frost = 0.85`, `frost_blur = 2.2`), active edge glow (`focus_light = 0.68`, `focus_light_color = 0xf2f7ffcc`), and dark adaptive toning (`tint_color = 0x0a0d1452`, `vibrancy_darkness = 0.35`, `adaptive_dim = 0.34`).
     - `quickshell_glass`: denser frosted popup/launcher preset (`blur_strength = 0.85`, `blur_iterations = 3`, `noise_strength = 0.01`, `bevel_size = 3.2`).
     - `quickshell_bar_glass`: tight capsule bar/OSD preset (`blur_strength = 0.65`, `edge_thickness_px = 10.0`, `edge_height = 16.0`, `bevel_size = 2.2`).
     - Excluded `"kitty-wave-bg"` (`widgets/KittyWaveOverlay.qml`) alongside wallpaper daemons so the wave layer does not double-refract behind Kitty.
   - **Before (`~/.config/hypr/modules/hyprglass.lua`, full previous 5-slider config):**
     ```lua
     local HYPRGLASS_ENABLED = true

     local GLASS = {
     	frost     = 0.30,
     	bubble    = 0.60,
     	rim_shine = 0.78,
     	prism     = 0.35,
     	smoke     = 0.32,
     }

     local function resolve_hyprglass_state(val)
     	if type(val) == "boolean" then
     		return val
     	elseif type(val) == "string" then
     		local s = val:lower():gsub("%s+", "")
     		return (s == "true" or s == "yes" or s == "on" or s == "1")
     	elseif type(val) == "number" then
     		return val ~= 0
     	end
     	return true
     end

     local function lerp(a, b, t)
     	t = math.max(0.0, math.min(1.0, t))
     	return a + (b - a) * t
     end

     local function build_preset(edge_scale, blur_boost)
     	return {
     		glass_opacity        = lerp(0.88, 0.97, GLASS.smoke),
     		blur_strength        = lerp(0.06, 0.72, GLASS.frost) + (blur_boost or 0.0),
     		blur_iterations      = (GLASS.frost > 0.18) and 2 or 1,
     		refraction_strength  = lerp(0.58, 1.32, GLASS.bubble) * (0.75 + 0.25 * edge_scale),
     		lens_distortion      = lerp(0.08, 0.36, GLASS.bubble) * edge_scale,
     		edge_thickness       = lerp(0.028, 0.058, GLASS.bubble) * (0.78 + 0.22 * edge_scale),
     		edge_thickness_px    = lerp(12.0, 28.0, GLASS.bubble) * edge_scale,
     		edge_height          = lerp(9.0, 24.0, GLASS.bubble) * edge_scale,
     		chromatic_aberration = lerp(0.08, 0.68, GLASS.prism) * (0.80 + 0.20 * edge_scale),
     		fresnel_strength     = lerp(0.45, 0.95, GLASS.rim_shine),
     		fresnel_reflection   = lerp(0.42, 0.92, GLASS.rim_shine),
     		fresnel_tint         = lerp(0.25, 0.48, GLASS.rim_shine),
     		bevel_strength       = lerp(0.42, 0.92, GLASS.rim_shine),
     		bevel_size           = lerp(1.3, 2.8, GLASS.rim_shine) * (0.70 + 0.30 * edge_scale),
     		bevel_angle          = 325.0,
     		bevel_tint           = lerp(0.28, 0.52, GLASS.rim_shine),
     		bevel_shadow         = lerp(0.12, 0.30, GLASS.rim_shine),
     		specular_strength    = lerp(0.62, 1.18, GLASS.rim_shine),
     		specular_angle       = 330.0,
     		noise_strength       = 0.0,
     		dark = {
     			brightness        = lerp(1.02, 0.80, GLASS.smoke),
     			contrast          = lerp(1.02, 1.12, GLASS.smoke),
     			saturation        = lerp(1.04, 1.20, GLASS.smoke),
     			vibrancy          = lerp(0.28, 0.48, GLASS.smoke),
     			vibrancy_darkness = lerp(0.06, 0.34, GLASS.smoke),
     			adaptive_dim      = lerp(0.06, 0.28, GLASS.smoke),
     		},
     		light = {
     			brightness     = lerp(1.16, 1.04, GLASS.smoke),
     			contrast       = 1.03,
     			saturation     = 1.05,
     			vibrancy       = 0.30,
     			adaptive_boost = 0.28,
     		},
     	}
     end
     ```

2. **`~/.config/hypr/modules/looknfeel.lua`**
   - Updated squircle corner geometry under `decoration` (`general.border_size = 0` unchanged):
     - **Before:** `rounding = 10`, `rounding_power = 10`
     - **After:** `rounding = 18`, `rounding_power = 3.0`

3. **`~/.config/kitty/kitty.conf`**
   - Updated glass pairing and typography while keeping `include ./color.conf` active for theme switching (obsidian base colors placed before `include ./color.conf` as fallbacks):
     - **Before:** `font_size 13.0`, `window_padding_width 14`, `cursor_shape block`, `cursor_trail 1`, `background_opacity 0.35` (no `background_blur`, `modify_font`, or `text_composition_strategy`).
     - **After:** `font_size 11.5`, `modify_font cell_height 112%`, `text_composition_strategy 1.0 0`, `window_padding_width 18 20`, `cursor_shape beam`, `cursor_trail 2`, `background_opacity 0.26`, `background_blur 0`.

### Rollback Commands
- `looknfeel.lua`: change `rounding = 18`, `rounding_power = 3.0` back to `rounding = 10`, `rounding_power = 10` and run `hyprctl reload`.
- `kitty.conf`: restore `font_size 13.0`, `window_padding_width 14`, `cursor_shape block`, `cursor_trail 1`, `background_opacity 0.35`, remove `modify_font`, `text_composition_strategy`, `background_blur`, and fallback color lines before `include ./color.conf`, then run `pkill -USR1 kitty`.
- `hyprglass.lua`: restore the `build_preset` 5-slider snippet above (with `terminal_glass = build_preset(1.00, 0.00)`, `quickshell_glass = build_preset(0.88, 0.05)`, `quickshell_bar_glass = build_preset(0.55, 0.03)`) and run `hyprctl reload`.

---

## 2026-12-11 — Remove `AsciiBackground.qml` & Keep Clean Optical `hyprglass.lua` Config

### Changes Made
1. **`~/.config/quickshell/AsciiBackground.qml` & `shell.qml`**
   - Removed `AsciiBackground.qml` and its instantiation (`AsciiBackground { id: asciiBg }`) from `shell.qml`.
2. **`~/.config/hypr/modules/hyprglass.lua`**
   - Kept the clean optical Liquid Glass presets (`terminal_glass`, `quickshell_glass`, `quickshell_bar_glass`, `blur_strength = 0.28`–`0.34`, `bevel_angle = 325.0`, `specular_angle = 330.0`, `edge_height = 8.5`–`15.0`, `edge_thickness_px = 10.0`–`18.0`, `refraction_strength = 0.72`–`0.88`, `fresnel_reflection = 0.58`–`0.68`) and removed the unused `quickshell-ascii-bg` layer exclusions.

### Rollback Commands
- Restore `AsciiBackground.qml` if needed: `git -C ~/.config/quickshell show 2e2f403:AsciiBackground.qml`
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

---

## 2026-12-17 — System Optimization & Purposeful Motion Micro-Interactions (`05663f0..HEAD`)

### Summary of Changes
1. **Runtime & Service Optimizations**:
   - `clipboard/ClipboardDrawer.qml`: Gated `imageItems`, `textItems`, and `fileItems` `filteredItems()` evaluation on `root.isVisibleSurface && root.stage === <1|2|3>` so closed drawers and inactive stages perform zero background filtering.
   - `services/NetworkService.qml`: Added `splitNmcliFields()` for escaped `\\:` parsing in `nmcli -t` output and gated `pollTimer` to run only when `menuOpen || (wifiEnabled && isConnected && connectionType === "wifi")`, relying on `nmcli monitor` when idle/disconnected.
   - `widgets/NetworkWidget.qml`, `widgets/BluetoothWidget.qml`: Deduplicated redundant `refresh()` / `scan()` invocations across `toggle()` / `onClicked` and `onOpenChanged`.
2. **Shared Micro-Interaction Components (`components/`)**:
   - `TapGlide.qml`, `ToggleSwitch.qml`, `GlassSelectionPill.qml`, `widgets/ControlCenterWidget.qml`, `powermenu/PowerMenu.qml`, `clipboard/ClipboardDrawer.qml`: **Squash** toggle knob stretch-and-land and front-edge-first **Tap Pill Glide** across switches and segmented controls.
   - `theme/Appearance.qml`, `components/PopupCard.qml`, `widgets/MediaIslandPopup.qml`: **Origin Aware Menu** computing exact per-anchor scale origin via `computeBarPopupOrigin()`.
   - `MagneticField.qml`, `powermenu/PowerMenu.qml`, `widgets/ControlCenterWidget.qml`, `components/PowerConfirmDialog.qml`: **Magnetic Button** pointer-tracking container and inner-label parallax depth.
   - `VelocityDragBubble.qml`, `widgets/AudioWidget.qml`, `widgets/MonitorWidget.qml`, `widgets/MediaIslandPopup.qml`: **Velocity Tilt** live value/timestamp drag bubbles swinging dynamically with drag velocity and settling to rest.
   - `HoldConfirmButton.qml`, `widgets/NetworkWidget.qml`, `widgets/BluetoothWidget.qml`, `clipboard/ClipboardDrawer.qml`: **Hold to confirm** with drain-back on early release for Wi-Fi `Forget`, Bluetooth `Forget`, and Clipboard `Clear Unpinned`.
   - `ProgressPillButton.qml`, `SkeletonShimmerRow.qml`, `widgets/NetworkWidget.qml`, `widgets/BluetoothWidget.qml`: **Button to Progress** morphing pills (`Connect`/`Join`/`Pair`) and **Skeleton Handoff** shimmer unveils while scanning.
   - `clipboard/ClipboardDrawer.qml`: **Search Expand** smooth unrolling search capsule (`Stages 2 & 3`).
   - `LiquidHeartButton.qml`, `services/ClipboardService.qml`, `clipboard/ClipboardFileRow.qml`, `clipboard/ClipboardTextRow.qml`, `clipboard/ClipboardImageCard.qml`: Glass **Liquid Heart** fill-and-slosh pin/favorite toggle across all clipboard item cards/rows.

### Rollback Commands
To revert to the previous state (`05663f0`):

```bash
cd "$HOME/.config/quickshell"
git checkout 05663f0 -- clipboard/ components/ powermenu/ services/ theme/ widgets/
rm -f components/HoldConfirmButton.qml \
      components/LiquidHeartButton.qml \
      components/MagneticField.qml \
      components/ProgressPillButton.qml \
      components/SkeletonShimmerRow.qml \
      components/TapGlide.qml \
      components/VelocityDragBubble.qml
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

---

## 2026-12-18 — Fixed-Width Bar Geometry & Elegance Refinement (`5ba15af..HEAD`)

### Summary of Changes
1. **Zero-Resize Compact Bar & Dead-Centered Clock**:
   - `bar/Bar.qml`: Added `lockedCompactWidth` so `compact` mode maintains a constant centered bar width independent of media playback or toggled button states; dead-centered `clockWidget` horizontally, clamped `NowBarPill.maxAllowedWidth` cleanly before `clockWidget`, and added subtle `1px × 12px` hairline separators grouping `[Bluetooth | Network]`, `[Audio | Monitor]`, and `[Battery | ControlCenter]`.
2. **Locked Widget Button Slots & Refined Bar Styling**:
   - `components/BarButton.qml`: Added `fixedWidth`, subtle borderless glass hover/active wash (`0.06` / `0.10` alpha), tabular numbers (`tnum`), and compact status indicator dot (`showDot`, `dotColor`).
   - `widgets/BluetoothWidget.qml`, `widgets/NetworkWidget.qml`: Replaced shifting `"Off"` / `"Scan…"` / `"No Net"` / truncated device strings with fixed `Appearance.barButtonHeight` icon controls accented by state and status dots.
   - `widgets/AudioWidget.qml`, `widgets/BatteryWidget.qml`, `widgets/MonitorWidget.qml`, `widgets/ControlCenterWidget.qml`, `widgets/ClockWidget.qml`: Locked horizontal widths (`62`, `52`, `26`, `92`, `128` scaled with `Fonts.scale()`) with tabular digits and compact dot indicator for `keepAwake` so toggling any setting leaves bar width and sibling positions unchanged.
   - `widgets/NowBarPill.qml`: Added `maxAllowedWidth` cap so media titles elide smoothly before overlapping the centered clock.

### Rollback Commands
To revert only the fixed-width bar refinement (`HEAD~1`):

```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

---

## 2026-12-18 — Touchpad Gesture Axis Locks & Deadzones (`~/.config/hypr/modules/gesture.lua`)

### Problem
On 3-finger horizontal workspace/window swipes (`workspace`) and 4-finger vertical volume swipes, the 4-finger horizontal brightness gesture triggered spuriously because `BRIGHTNESS_THRESHOLD = 4` fired immediately with zero initial lead-in deadzone and zero orthogonal axis dominance lock. (An intermediate `hl.timer` `oneshot` cooldown experiment blocked custom gestures after `workspace.active` expired the timer and was removed.)

### Changes Made (`~/.config/hypr/modules/gesture.lua`)
- Configured Hyprland compositor swipe locking (`workspace_swipe_direction_lock = true`, `workspace_swipe_direction_lock_threshold = 12`, `workspace_swipe_cancel_ratio = 0.4`).
- Added self-contained per-stroke `step_axis_state()` axis locking & activation deadzones (no global timers or shared lock state):
  - 4-finger horizontal brightness: `arm_deadzone = 9`, `axis_ratio = 1.45`, `BRIGHTNESS_THRESHOLD = 6`, `BRIGHTNESS_STEP_PCT = 2`.
  - 4-finger vertical volume: `arm_deadzone = 5`, `axis_ratio = 1.25`, `VOLUME_THRESHOLD = 9`.
  - 3-finger vertical clipboard close: `arm_deadzone = 6`, `axis_ratio = 1.3`.

### Rollback Commands
To restore the previous `~/.config/hypr/modules/gesture.lua`:

```bash
cat <<'EOF' > "$HOME/.config/hypr/modules/gesture.lua"
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

local three_finger_up_accum = 0
hl.gesture({
	fingers = 3,
	direction = "vertical",
	---@diagnostic disable-next-line: assign-type-mismatch
	action = {
		start = function()
			three_finger_up_accum = 0
		end,
		update = function(e)
			if e.delta.y < 0 then
				three_finger_up_accum = three_finger_up_accum + e.delta.y
				if three_finger_up_accum <= -8 then
					hl.exec_cmd("qs ipc call clipbar closeAtOnce")
					three_finger_up_accum = 0
				end
			else
				three_finger_up_accum = 0
			end
		end,
		["end"] = function()
			three_finger_up_accum = 0
		end,
		finish = function()
			three_finger_up_accum = 0
		end,
	},
})

local delta_accumulator = 0
-- Higher = less sensitive (requires longer swipe)
-- Lower  = more sensitive (faster change)
local VOLUME_THRESHOLD = 9

local function change_volume(delta)
	delta_accumulator = delta_accumulator + delta

	if delta_accumulator <= -VOLUME_THRESHOLD then
		local steps = math.floor((-delta_accumulator) / VOLUME_THRESHOLD)
		delta_accumulator = delta_accumulator + (steps * VOLUME_THRESHOLD)
		local act = (steps == 1) and "raise-fine" or ("raise" .. steps)
		hl.exec_cmd("qs ipc call osd outputVolume " .. act)
	elseif delta_accumulator >= VOLUME_THRESHOLD then
		local steps = math.floor(delta_accumulator / VOLUME_THRESHOLD)
		delta_accumulator = delta_accumulator - (steps * VOLUME_THRESHOLD)
		local act = (steps == 1) and "lower-fine" or ("lower" .. steps)
		hl.exec_cmd("qs ipc call osd outputVolume " .. act)
	end
end

hl.gesture({
	fingers = 4,
	direction = "vertical",
	---@diagnostic disable-next-line: assign-type-mismatch
	action = {
		start = function()
			delta_accumulator = 0
		end,
		update = function(e)
			change_volume(e.delta.y)
		end,
		["end"] = function()
			delta_accumulator = 0
		end,
		finish = function()
			delta_accumulator = 0
		end,
	},
})

local brightness_delta_accumulator = 0
local BRIGHTNESS_THRESHOLD = 4
local BRIGHTNESS_STEP_PCT = 2

-- 4-finger horizontal swipe for backlight brightness:
-- Proportional delta preservation allows full 0%..100% sweeps without losing fast swipe velocity.
local function change_brightness(delta)
	brightness_delta_accumulator = brightness_delta_accumulator + delta

	if brightness_delta_accumulator >= BRIGHTNESS_THRESHOLD then
		local steps = math.floor(brightness_delta_accumulator / BRIGHTNESS_THRESHOLD)
		brightness_delta_accumulator = brightness_delta_accumulator - (steps * BRIGHTNESS_THRESHOLD)
		hl.exec_cmd("qs ipc call osd brightness raise" .. (steps * BRIGHTNESS_STEP_PCT))
	elseif brightness_delta_accumulator <= -BRIGHTNESS_THRESHOLD then
		local steps = math.floor((-brightness_delta_accumulator) / BRIGHTNESS_THRESHOLD)
		brightness_delta_accumulator = brightness_delta_accumulator + (steps * BRIGHTNESS_THRESHOLD)
		hl.exec_cmd("qs ipc call osd brightness lower" .. (steps * BRIGHTNESS_STEP_PCT))
	end
end

hl.gesture({
	fingers = 4,
	direction = "horizontal",
	---@diagnostic disable-next-line: assign-type-mismatch
	action = {
		start = function()
			brightness_delta_accumulator = 0
		end,
		update = function(e)
			change_brightness(e.delta.x)
		end,
		["end"] = function()
			brightness_delta_accumulator = 0
		end,
		finish = function()
			brightness_delta_accumulator = 0
		end,
	},
})
EOF
hyprctl reload
```

---

## 2026-12-18 — Smoked Menu Optics, Pitch-Black Bar Chassis & Glass Option Capsules (`e975c9b..HEAD`)

### Summary of Changes
1. **Crisp Menu Readability & Anti-Ghosting Optics (`~/.config/hypr/modules/hyprglass.lua`, `theme/Theme.qml`, `components/GlassPanel.qml`, `widgets/ControlCenterWidget.qml`)**:
   - Eliminated interior RGB doubling/ghosting and bright-wallpaper washout in `quickshell_glass` and `quickshell_bar_glass` by locking interior refraction (`refraction_spread = 0.0`, `lens_distortion = 0.0`), narrowing `edge_thickness_px` to `8.0`, reducing `chromatic_aberration` (`0.05` / `0.04`), and using smoked obsidian tint (`0x05070bd8` / `0x05070bd4`, `brightness = 0.58–0.62`, `adaptive_dim = 0.68–0.75`, `adaptive_boost = 0.0`) across both dark and light themes.
   - Excluded `quickshell-bar` from HyprGlass (`hg.layer("quickshell-bar", { exclude = true })`) so the `#000000` bar bezel renders with zero shader halo.
   - `components/GlassPanel.qml`: Added `property bool pitchBlack: false` (`#000000` fill with `0.10` white hairline stroke and hidden inner sheen) and calibrated `liquidGradient` obsidian dark stop alphas (`0.62..0.74` on light wallpapers under HyprGlass).
   - `theme/Theme.qml`: Increased `glassLabel` (`0.90` alpha) and `glassSubtext` (`0.72` alpha); updated `ControlCenterWidget.qml` labels, headers, and `QuickControlChip` tiles to use those high-contrast tokens.
2. **Pitch-Black Bar with Liquid Glass Option Capsules (`bar/Bar.qml`, `components/BarButton.qml`, `widgets/WorkspacesWidget.qml`, `widgets/BatteryWidget.qml`, `widgets/NowBarPill.qml`, `widgets/ClockWidget.qml`)**:
   - Set `pitchBlack: true` on `barBackground`, `leftIslandBg`, `centerIslandBg`, and `rightIslandBg` in `bar/Bar.qml`.
   - Styled interactive bar controls as subtle frosted Liquid Glass capsules (`0.055` resting / `0.105` hover / `0.15` active white fill, `1px` `0.10` / `0.20` / `accent` hairline border, top optical sheen gradient).
3. **Symmetrical Compact Spacing Without Resize (`bar/Bar.qml`, `widgets/BatteryWidget.qml`, `widgets/ClockWidget.qml`, `widgets/ControlCenterWidget.qml`, `README.md`)**:
   - Replaced `lockedCompactWidth` (`820px` minimum) with `compactBarWidth` so `compact` mode hugs `[leftSection]  [Clock]  [rightSection]` with uniform `Appearance.barSectionSpacing` gaps and no empty left-side void when `NowBarPill` is hidden.
   - Computed compact `NowBarPill.maxAllowedWidth` without referencing `clockWidget.x` (avoiding binding loops) while preserving fixed button widths (`Battery` `48`, `ControlCenter` `86`, `Clock` `122`, `Audio` `62` scaled by `Fonts.scale()`) so widget toggles still change bar width by `0px`.

### Rollback Commands
To revert the QuickShell bar, menu glass contrast, and documentation changes:

```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

To also remove `quickshell-bar` from the HyprGlass exclude list, edit `~/.config/hypr/modules/hyprglass.lua` to restore `hg.layer("quickshell-bar", { preset = "quickshell_bar_glass", mask_mode = "contour" })` and run `hyprctl reload`.

---

## 2026-12-18 — Behavioral Coding Guidelines Skill & `AGENTS.md` Merge (`183b194..HEAD`)

### Summary of Changes
1. **Global Skill Created (`~/.agents/skills/behavioral-guidelines/SKILL.md`)**:
   - Added a cross-project Antigravity skill capturing the four core guidelines: *Think Before Coding*, *Simplicity First*, *Surgical Changes*, and *Goal-Driven Execution*.
2. **Project Rules Merged (`AGENTS.md`)**:
   - Merged the behavioral guidelines directly into Sections 0 and 1 of `AGENTS.md` (explicit assumptions/tradeoffs, minimal non-speculative code, surgical edits restricted to requested scope with `qmlformat` applied only to modified QML files, and goal-driven verifiable plans) while preserving all QuickShell verification, privacy, Mornye UI, and git constraints.

### Rollback Commands
```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
rm -rf "$HOME/.agents/skills/behavioral-guidelines"
```

---

## 2026-12-19 — Flush Apple-Style Black Notch, Borderless Monochrome Bar & Widget Cleanup (`0361776..HEAD`)

### Summary of Changes
1. **Flush Apple-Style Black Notch (`bar/Bar.qml`, `components/GlassPanel.qml`, `~/.config/hypr/modules/looknfeel.lua`)**:
   - Removed the `1px` white border on `pitchBlack` panels (`GlassPanel.qml`), flattened the screen-facing corners (`topLeftRadius: 0`, `topRightRadius: 0` on top edge) with `14px` bottom radius, and added `14×14` concave `Canvas` corner fillets (`leftNotchEar`, `rightNotchEar`) so the bar connects seamlessly into the bezel.
   - Hidden `barAudioRim` in `compact` notch mode and set `gaps_out = 2` in `~/.config/hypr/modules/looknfeel.lua` (tight `2px` gap matching `gaps_in = 2`, windows at `y = 32` below the `30px` notch).
2. **Removed All Button Backgrounds & Restored Minimal Monochrome Bar (`components/BarButton.qml`, `widgets/WorkspacesWidget.qml`, `widgets/BatteryWidget.qml`, `widgets/ClockWidget.qml`, `widgets/BluetoothWidget.qml`, `widgets/NetworkWidget.qml`, `widgets/NowBarPill.qml`)**:
   - Stripped all capsule fills, borders, and top specular sheen rectangles back to transparent (`border.width: 0`) across all bar controls.
   - Unified all bar icons, dots, active workspace pill (solid white with `#000000` glyph), and labels onto monochrome white/gray tones against `#000000`.
3. **Removed Clutter & Duplicate Controls (`widgets/AudioWidget.qml`, `widgets/MonitorWidget.qml`, `widgets/BatteryWidget.qml`, `widgets/ControlCenterWidget.qml`, `bar/Bar.qml`, `README.md`)**:
   - `AudioWidget.qml`: Removed `"Mute"` text so muted state renders icon-only while preserving fixed `62px` slot width (`0px` resize).
   - `MonitorWidget.qml`: Switched bar icon from the gear-like `brightness_high` glyph to `Icons.display` (`"monitor"`).
   - `BatteryWidget.qml` & `ControlCenterWidget.qml`: Removed the duplicate `POWER PROFILE` row and unused `powerService` prop from `BatteryWidget.qml` (resizing popup height to `194` / `170`) and replaced `"Saver"`/`"Bal"`/`"Turbo"` text on `ControlCenterWidget`'s bar button with the monochrome `speed` icon and CPU `%` (`fixedWidth: 52`).

### Rollback Commands
```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

To restore the previous outer window gap, set `gaps_out = 4` in `~/.config/hypr/modules/looknfeel.lua` and run `hyprctl reload`.

---

## 2026-12-19 — Modern Calendar Redesign & Evenly Distributed Bar Spacing (`dc9ec79..HEAD`)

### Summary of Changes
1. **Calendar Popup Redesign (`widgets/ClockWidget.qml`)**:
   - Replaced the centered hero icon, oversized `34px` date label, misaligned `"W"` week-number rail, and shifting bottom month bar with a compact `318×374` Apple-style layout: weekday + date header with live `tnum` time (switching to a one-click `Today` pill when browsing other months), fixed left/right month navigation chevrons (`chevron_left` / `chevron_right`), clean `7 × 42px` grid (`Su`–`Sa` with softer weekend tones, circular `28×28` today badge, hover tints, clickable adjacent-month jump), and a quiet footer showing ISO week, day of year, and slim year-progress bar.
2. **Evenly Distributed Bar Widget Spacing (`bar/Bar.qml`, `components/BarButton.qml`, `widgets/AudioWidget.qml`, `widgets/BatteryWidget.qml`, `widgets/BluetoothWidget.qml`, `widgets/ClockWidget.qml`, `widgets/ControlCenterWidget.qml`, `widgets/MonitorWidget.qml`, `widgets/NetworkWidget.qml`, `README.md`)**:
   - Removed the two `|` divider items in `rightSection` and changed `columnSpacing` to a uniform `11px` across all 6 controls; tightened `BarButton` icon-text spacing to `4px` and added `compactLeftGap` (`2px` when `NowBarPill` is hidden) so visual ink-to-ink gaps stay balanced across the entire notch.
   - Tightened fixed widget widths to match real glyph ink (`Bluetooth`/`Network`/`Monitor`: `20`, `Audio`: `54`, `Battery`: `36`, `ControlCenter`: `46`, `Clock`: `112` scaled by `Fonts.scale()`) and kept muted `AudioWidget` displaying dimmed `volume%` alongside the slashed speaker icon (zero `"Mute"` word, zero blank hole, `0px` bar resize across toggles).

### Rollback Commands
```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

---

## 2026-12-19 — Suppress Bar Popup Hover Re-Open After Dismiss (`7dc2311..HEAD`)

### Summary of Changes
- `components/PopupCard.qml`, `widgets/NowBarPill.qml`, `widgets/MediaIslandPopup.qml`: Added `suppressHoverReopen` and a `400ms` `lastDismissAt` cooldown so clicking a bar widget (or dismissing via Escape/outside click) while the cursor remains on it does not immediately restart `hoverOpenTimer`, and restricted the fullscreen `outsideMaskItem` input mask to `(root.open && !root.hoverOpened)` so closing a hover-opened popup never triggers a pointer hover flap on the bar button.

### Rollback Commands
```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```

---

## 2026-12-19 — Time-Only Expanding Notch, Minimal Control Center & PowerMenu Polish (`3648e9e..HEAD`)

### Summary of Changes
1. **Hover-Expanding Time-Only Notch (`bar/Bar.qml`, `widgets/ClockWidget.qml`, `theme/Appearance.qml`, `components/PopupCard.qml`, `widgets/MediaIslandPopup.qml`)**:
   - Added `Appearance.activeBarPopup` tracking so the `compact` notch collapses cleanly to a `100×30` black notch displaying only `HH:mm` when idle, smoothly expands (`220ms OutQuint`) to reveal all bar widgets on hover or while any popup is open, and collapses back after a `380ms` leave grace timer.
2. **Aesthetic Control Center Redesign (`widgets/ControlCenterWidget.qml`)**:
   - Replaced the colored bordered boxes, `SAVER` badge, orange `Peak` pill, and teal toggle frames with a minimal obsidian layout: clean `System` + uptime header, borderless frosted `Saver | Balanced | Turbo` `TapGlide` switcher, hairline-divided 3-column `CPU | RAM | TEMP` strip with `2px` white meters, borderless white sparkline, quiet single-line `Peak` readout, macOS-style solid-white active 2×2 quick toggles, and borderless `Activity Monitor ›` row.
3. **PowerMenu Overlay Polish (`powermenu/PowerMenu.qml`)**:
   - Replaced the loud accent-filled tab pill, heavy track border, accent wallpaper border, and accent scrollbars with a borderless recessed tab track, frosted white active tab indicator, subtle `1.5px` white border on selected wallpaper cards, hover-only wallpaper title scrim, and monochrome scrollbars.

### Rollback Commands
```bash
cd "$HOME/.config/quickshell"
git revert --no-edit HEAD
./scripts/verify.sh --all
pkill -x qs; qs -d &
```






