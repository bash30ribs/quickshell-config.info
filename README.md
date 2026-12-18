# QDeck · Mornye Liquid Glass Desktop Shell

> A next-generation, Apple-grade translucent liquid glass desktop environment for **Hyprland** on Linux, powered by **QuickShell** (Qt 6 / QML).

---

## 💎 What We Are Building

**QDeck** is a modern, high-fidelity desktop shell engineered to bring the optical sophistication and tactile physics of **Apple visionOS and macOS Liquid Glass** to modern Linux Wayland environments.

Built natively on top of the **QuickShell** runtime root (`shell.qml`) and integrated directly with the **Hyprland** Wayland compositor, QDeck replaces flat panels with translucent optical surfaces, purposeful motion physics, GPU compositor shader synchronization, and an album/wallpaper color-harmony engine.

---

## 🌟 Key Architecture & Pillars

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                              QUICKSHELL RUNTIME ROOT                             │
│                                    (shell.qml)                                   │
└──┬──────────┬──────────┬───────────┬────────────┬──────────┬───────────┬─────────┘
   │          │          │           │            │          │           │
┌──▼──┐   ┌───▼───┐  ┌───▼───┐   ┌───▼────┐   ┌───▼────┐  ┌──▼───┐   ┌───▼─────┐
│ BAR │   │  OSD  │  │LAUNCH │   │ POWER  │   │CLIPBAR │  │ SNIP │   │ NOTIFS  │
│(4x4)│   │(+BT)  │  │(4-Mode)   │& THEME │   │(3-Stage│  │(HUD) │   │ + AUDIT │
└──┬──┘   └───┬───┘  └───┬───┘   └───┬────┘   └───┬────┘  └──┬───┘   └───┬─────┘
   │          │          │           │            │          │           │
┌──▼──────────▼──────────▼───────────▼────────────▼──────────▼───────────▼─────────┐
│                    CENTRAL MORNYE LIQUID GLASS DESIGN SYSTEM                     │
│  (GlassPanel · PopupCard · TapGlide · MagneticField · HoldConfirm · Theme/Icons) │
└──┬───────────────────────────────────┬─────────────────────────────────┬─────────┘
   │                                   │                                 │
┌──▼──────────────────┐   ┌────────────▼───────────────┐   ┌─────────────▼─────────┐
│   HYPRLAND & GPU    │   │    LINUX SYSTEM BACKENDS   │   │   DYNAMIC HARMONY     │
│ HyprGlass Shaders   │   │ PipeWire · BlueZ · UPower  │   │ Wallpaper + Album Art │
│ Dual-Kawase · Layer │   │ sysfs · NM · logind · D-Bus│   │ Autocorrelation Sync  │
└─────────────────────┘   └────────────────────────────┘   └───────────────────────┘
```

### 1. Mornye Liquid Glass & HyprGlass Integration
- **Hardware-Accelerated GPU Shaders (`HyprGlass`)**: Pairs with Hyprland's `hyprglass` plugin (`modules/hyprglass.lua` + `qdeck glass` / `theme` IPC sync) for crystal-clear refraction, rim chamfering, Fresnel reflections, focus edge glow, and live contour masking across QuickShell layers.
- **Native Dual-Kawase Blur Fallback**: Layers request Wayland blur rules (`namespace = "^quickshell-.*"`) via Hyprland LayerShell V1.
- **Optical Tokens (`theme/Appearance.qml`)**: Centralized optical calibration (`glassClarity: 0.82`, `glassRimIllumination: 0.65`, `glassSpecularIntensity: 0.85`, `glassRefractionStrength: 0.85`, `glassInnerBevel: 0.55`, `glassChromaticDispersion: 0.6`) with calibrated `liquid`, `frosted`, `clear`, and `flat` surface tiers plus spring presets ($m=1, k=420, c=24$).

### 2. Universal Dynamic Wallpaper & Album Harmony
- **Color Palette Extraction (`src/qdeck-wallpaper-palette.py`)**: Extracts high-clarity accents from both desktop wallpapers and live MPRIS album artwork using weighted HSV scoring while filtering muddy tones.
- **Luminance Adaptivity**: Adjusts glass contrast and border illumination automatically across bright or dark wallpapers (`Theme.qml`, `themes/colors.toml`, and `wallpaper-palette.json`).

### 3. Modular Bar Geometry (4 Modes × 4 Edges, Flush Monochrome Notch)
The status bar (`bar/Bar.qml`) supports **4 layout modes** (`floating`, `islands`, `wide`, `compact`) and **4 docked screen edges** (`top`, `bottom`, `left`, `right`):
- **Apple-Style Connected Black Notch**: In `compact` horizontal mode, `barBackground` uses `GlassPanel` `pitchBlack: true` (solid `#000000`, `border.width: 0`, flat against the screen edge) joined to two `14×14` concave `Canvas` corner fillets (`leftNotchEar`, `rightNotchEar`) so the bar merges seamlessly into the bezel, with `gaps_out = 2` leaving a tight `2px` breather above tiled windows.
- **Borderless Monochrome Controls**: All bar items (`BarButton`, `WorkspacesWidget`, `BatteryWidget`, `NowBarPill`, and vertical `ClockWidget`) sit directly on `#000000` with transparent backgrounds, zero borders, and minimal monochrome white/gray states.
- **Tight Symmetrical Compact Width & Fixed-Width Slots**:
  - `compactBarWidth` hugs active sections cleanly with uniform `barSectionSpacing` gaps around `ClockWidget`, and `NowBarPill.maxAllowedWidth` avoids circular bindings.
  - `BluetoothWidget`, `NetworkWidget`, and `MonitorWidget` (`Icons.display`) render compact `20px` icon controls; `AudioWidget` shows dimmed `volume%` with a slashed speaker icon when muted (omitting `"Mute"` and eliminating empty gaps); `ControlCenterWidget` displays the CPU icon and `%` (keeping `Saver | Balanced | Turbo` exclusively inside its popup without duplicating it in `BatteryWidget`).
  - `AudioWidget`, `BatteryWidget`, `MonitorWidget`, `ControlCenterWidget`, and `ClockWidget` lock tight scaled horizontal widths (`54`, `36`, `20`, `46`, and `112` px via `Fonts.scale()`) with uniform `11px` spacing and tabular digits (`tnum`)—no extra dividers—so every visual gap is even and toggling any control changes bar width by `0px`.

---

## 🎯 Purposeful Motion & Micro-Interactions (`components/`)

Reusable motion primitives applied selectively only where interactive UX genuinely benefits:

| Interaction | Component(s) | Applied Where |
|---|---|---|
| **Squash Toggle** | `ToggleSwitch.qml` + `TapGlide.qml` | Mute, Wi-Fi, and Bluetooth switches stretch horizontally mid-slide and compress subtly (`height - stretch * 0.25`) before settling round. |
| **Tap Pill Glide** | `TapGlide.qml`, `GlassSelectionPill.qml` | `ControlCenterWidget` power profile switcher (`Saver \| Balanced \| Turbo`), `PowerMenu` header tabs (`Session \| Themes \| Wallpapers`), and `ClipboardDrawer` stage tabs (`Screenshots \| Text \| Files`) lead with the front edge (`120` ms `OutCubic`) and glide the trailing edge in (`245` ms `OutQuart`). |
| **Origin-Aware Menus** | `Appearance.computeBarPopupOrigin()`, `PopupCard.qml`, `MediaIslandPopup.qml` | Every bar popup and the media island scale (`0.90 -> 1.0`) directly out of the exact bar widget coordinate clicked/hovered instead of a generic top/bottom center. |
| **Magnetic Action Tiles** | `MagneticField.qml` | Large action targets (`PowerMenu` 64×64 Session tiles, `PowerConfirmDialog` Confirm/Cancel buttons, `ControlCenterWidget` `Activity Monitor` pill) lean gently toward the cursor with deeper inner-label parallax. |
| **Velocity Tilt** | `VelocityDragBubble.qml` | Audio sliders (Output, Input, App Streams), Display Brightness slider, and the `MediaIslandPopup` scrub handle display floating percentage/timestamp pills that swing proportionally with drag velocity (`dx / dt`) and settle smoothly back to `0°` on pause/release. |
| **Hold to Confirm** | `HoldConfirmButton.qml` | Destructive actions—Wi-Fi `Forget`, Bluetooth `Forget`, and Clipboard `Clear unpinned`—fill smoothly while held (`650`–`720` ms) and drain back on early release to prevent accidental deletion. |
| **Button to Progress** | `ProgressPillButton.qml` | Network (`Connect` / `Join`) and Bluetooth (`Connect` / `Pair`) buttons morph into animated progress tracks while busy and return smoothly when finished or timed out. |
| **Skeleton Handoff** | `SkeletonShimmerRow.qml` | Empty Wi-Fi (`OTHER NETWORKS`) and Bluetooth (`AVAILABLE DEVICES`) scan lists display 3 shimmering skeleton rows that crossfade seamlessly into real results on arrival. |
| **Search Expand** | `ClipboardDrawer.qml` (`searchExpandCapsule`) | Stage 2 & 3 search starts as a `28×28` circular icon button that unrolls smoothly across the header (`28 -> full width`) while sliding the magnifying glass aside. |
| **Liquid Heart Favorites** | `LiquidHeartButton.qml` + `ClipboardService.qml` | Vector `Canvas` heart toggle on clipboard files, text notes, and screenshots fills from bottom to top (`420` ms), sloshes a clipped sine wave meniscus (`740` ms), bounces, and syncs persistently across pinned re-sorts via `togglePin`. |

---

## 🧩 Complete Desktop Shell Suite

### 📊 Status Modules & Hover-Reveal Popups
Every bar status item supports click toggling and smooth `1.3s` hover popups (`PopupCard.qml`):
- **⚡ Control Center (`ControlCenterWidget.qml`)**:
  - **One-Tap Governor & Hardware Telemetry**: `TapGlide` switcher across `powerprofilesctl` (`Saver`, `Balanced`, `Turbo`), live CPU usage, RAM GB bar, core temperature bar, real-time CPU sparkline history (`Samples`), and highest CPU `Top Task` readout.
  - **2×2 Quick Controls**: Persistent **Alerts / DND** (`notifications.json`), compositor **Blur** toggle, **Keep Awake** idle inhibitor (`PowerService` + Hyprland `IdleInhibitor` + amber corner indicator dot on bar), and **Snip Screen** launcher (`snipping` IPC).
  - **Quick Bar Controls**: Right-click bar item for instant Turbo toggle; scroll wheel to cycle profiles; launch terminal `btop` via `Activity Monitor`.
- **🎵 Now Playing & Media Island (`NowBarPill.qml` & `MediaIslandPopup.qml`)**:
  - Borderless song-title-only pill (`NowBarPill`) shown only while music plays or during pause grace/open island, clamped smoothly (`maxAllowedWidth`) so it never pushes the centered clock.
  - **Inside-Glyph Lyric Progress Sweep (`LyricProgressText.qml`)**: Progressively sweeps active theme + extracted album poster colors strictly inside song title glyph outlines on both the bar pill and expanded popup.
  - **Smooth Hover Island (`MediaIslandPopup`)**: Hover reveal (`1.3s` hold-open grace) with rounded artwork thumbnail, source app badge, dynamic album accent tint, velocity-tilted progress scrubber, and borderless transport controls (`Prev`, `Play/Pause`, `Next`).
  - **Real-Time PipeWire Beat Sync (`qdeck-audio-sync.c`, `AudioSyncService.qml`, `KittyWaveOverlay.qml`)**: Lock-free autocorrelation BPM & bass/beat tracking with GPU curve ribbons behind translucent terminal windows.
- **🔋 Battery (`BatteryWidget.qml`)**: Fixed-width percentage & charging bolt readout backed by UPower + `qdeck-battery-info`, plus charge cycle count, health percentage, wattage, and quick profile toggle.
- **🔊 PipeWire Audio Mixer (`AudioWidget.qml`)**: Output/Input sliders with `VelocityDragBubble`, `Squash` master mute switch, default sink/source pickers, and per-app stream volume sliders.
- **🌐 Network & Wi-Fi (`NetworkWidget.qml`)**: Live RX/TX throughput rates, gateway & internet ping, DNS segmented switcher (`DHCP`, `Cloudflare`, `Google`), known & available Wi-Fi lists with `SkeletonShimmerRow` scanning handoff, `ProgressPillButton` connection morphing, `HoldConfirmButton` `Forget`, inline password entry, and live Wi-Fi QR code sharing (`qdeck-network-qr`). Optimized `NetworkService.qml` escapes `nmcli -t` colons (`splitNmcliFields`) and disables idle polling when disconnected (relying on `nmcli monitor`).
- **📶 Bluetooth (`BluetoothWidget.qml`) + `BluetoothOsd.qml`**: Native BlueZ adapter discovery (`SkeletonShimmerRow`), pairing/connecting `ProgressPillButton`, `HoldConfirmButton` device forget, battery reporting, and event-driven `BluetoothOsd` connect/disconnect notifications with `1200ms` BlueZ handshake debounce.
- **🖥️ Monitor & Display (`MonitorWidget.qml`)**: Velocity-tilted brightness slider (`0`–`100%`), stepped global UI text size slider (`text-size` persistence), and monitor refresh rate selector.
- **📅 Clock & Calendar (`ClockWidget.qml`)**: Fixed-width day + tabular time display, year progress gauge & percentage, active date pill, ISO week numbers, and multi-month navigation.
- **🗂️ Workspaces (`WorkspacesWidget.qml`)**: Dynamic Hyprland workspace capsules with occupied states and mouse-wheel workspace switching.

### ⚡ Transparent Shortcut OSD (`Osd.qml` & `OsdService.qml`)
- Translucent squircle glass OSD for Output/Input Volume (`raise`, `lower`, `mute-toggle`, fine steps), Backlight Brightness (`raise`, `lower`, `toggle-display`, `cycle`), Caps/Num Lock & Touchpad toasts (`qdeck-lockstate-monitor.c`), Keep Awake, and Refresh Rate confirmations.

### 📸 Custom Liquid Glass Snipping Overlay & Direct Print Screen (`snipping/`)
- **Direct Full-Screen Capture (`Print`)**: Saves and copies full screen capture immediately via `qdeck screenshot output`.
- **Interactive Windows-Style Snipping HUD (`Super + Shift + S` / `qs ipc call snipping toggle`)**:
  - Backed by `SnippingOverlay.qml` + `src/qdeck-snip.py`.
  - Supports **Rectangle**, **Window**, and **Fullscreen** capture modes, timed capture delay, optional cursor inclusion, backdrop freezing, and post-capture workflow actions (**Save & Copy**, **Copy**, **Annotate** in `swappy`, or **OCR** text extraction).

### 📋 3-Stage Workspace Shelf & Clipboard Drawer (`clipboard/`)
Glide down on the top bar with two fingers (`scrollGestureEnabled` / touch drag) or press `Super + V` (`qs ipc call clipboard toggle`):
- **Stage 1 (`Screenshots`)**: Horizontal carousel (`ClipboardImageCard`) with Lanczos thumbnails, Swappy edit brush, Wayland `text/uri-list` drag-and-drop, and `LiquidHeartButton` favorite pinning.
- **Stage 2 (`Text`)**: Inline `+ Add Note` composer, URL/Code/Color-swatch classification, one-click paste, copy, and `LiquidHeartButton` pinning (`ClipboardTextRow`).
- **Stage 3 (`Files`)**: File storage picker (`+ Add File`), open/reveal-in-Nautilus controls, drag-and-drop, and `LiquidHeartButton` pinning (`ClipboardFileRow`).
- **Shared Controls**: `TapGlide` segmented stage tabs, unrolling **Search Expand** (`Stage 2 & 3`), `HoldConfirmButton` **Clear unpinned** safeguard, progressive upward step-back, 3-finger instant dismissal (`closeAtOnce`), and off-screen `filteredItems()` evaluation gated strictly to active visibility & stage.

### 🖐️ Continuous Touchpad Gestures (`~/.config/hypr/modules/gesture.lua`)
Engineered with per-stroke activation deadzones, orthogonal axis dominance ratios (`step_axis_state`), and Hyprland compositor swipe locking (`workspace_swipe_direction_lock = true`, threshold `12`, cancel ratio `0.4`) so adjacent gestures never collide:
- **3-Finger Horizontal**: Hyprland `workspace` switching across virtual desktops.
- **3-Finger Vertical (Up)**: Instant ClipBar drawer dismissal (`closeAtOnce`, `arm_deadzone = 6`, `axis_ratio = 1.3`).
- **4-Finger Vertical**: Smooth PipeWire output volume (`arm_deadzone = 5`, `axis_ratio = 1.25`, `VOLUME_THRESHOLD = 9`).
- **4-Finger Horizontal**: Display backlight brightness (`arm_deadzone = 9`, `axis_ratio = 1.45`, `BRIGHTNESS_THRESHOLD = 6`, `2%` steps) guarded against accidental misfires during workspace or volume strokes.

### ⚙️ Unified Power, Session Chords, Theme & Wallpaper Switcher (`powermenu/`)
Bottom glass modal (`PowerMenu.qml`) with `TapGlide` tab pill switching across:
- **Session Actions**: `Lock`, `Log Out`, `Restart`, `Power Off` with `MagneticField` hover parallax, modal confirmation dialog (`PowerConfirmDialog.qml`), and instant two-key chords (`lk`, `lo`, `rt`, `po`).
- **Theme Switcher**: Live color scheme gallery switching system themes & palettes (`ThemeSwitcherService.qml`).
- **Wallpaper Switcher (`awww`)**: Pre-cached 16:9 wallpaper gallery (`WallpaperSwitcherService.qml`, `qdeck-wallpaper`, `qdeck-wallpaper-thumbs.py`) with smooth circular bloom transitions.

### 🚀 Spotlight-Style Application Launcher (`launcher/`)
Unified modal launcher (`AppLauncher.qml` & `LauncherModel.js`) supporting 4 modes: **Applications**, **Run Command**, **File Search**, and **Active Windows**.

### 🔒 Polkit Agent, Desktop Notifications & Silent Audit Daemon
- **Polkit Authentication Agent (`polkit/`)**: Centered translucent dialog with masked password entry, error feedback, and PAM session cancellation.
- **Desktop Notifications (`notifications/`)**: Executive floating screenshot preview HUD with direct click/Swappy actions, liquid glass notification cards, `notifications.json` history, and DND state.
- **Silent System Audit (`src/qdeck-audit-daemon.py`)**: Background Hyprland socket tracker logging window focus, launches, titles, and durations with `0.0%` GUI interruption (`qdeck report`, `qdeck report --last`, `qdeck audit status`, `qdeck audit log`).

---

## 🛠️ IPC Command Reference

Control any part of the shell programmatically using `qs ipc`:

```bash
# ── Bar Popups, Edge Docking & Layout Modes ──────────────────────────────────
qs ipc call barpopups toggle clock         # Toggle calendar popup
qs ipc call barpopups toggle audio         # Toggle audio mixer popup
qs ipc call barpopups toggle network       # Toggle network popup
qs ipc call barpopups toggle bluetooth     # Toggle bluetooth popup
qs ipc call barpopups toggle battery       # Toggle battery popup
qs ipc call barpopups toggle monitor       # Toggle display popup
qs ipc call barpopups toggleControlCenter  # Toggle Control Center popup
qs ipc call barpopups toggle clipboard     # Toggle clipboard drawer

qs ipc call barpopups setMode floating     # Modes: floating | islands | wide | compact
qs ipc call barpopups nextMode             # Cycle layout modes (+ hidden state)
qs ipc call barpopups getMode              # Query active mode
qs ipc call barpopups setEdge top          # Edges: top | bottom | left | right
qs ipc call barpopups getEdge              # Query docked screen edge
qs ipc call bar toggle                     # Toggle bar visibility (show | hide | toggle)

# ── Shortcut OSD & Hardware Toggles ──────────────────────────────────────────
qs ipc call osd outputVolume raise         # Output volume (+5%, lower, mute-toggle)
qs ipc call osd brightness raise           # Backlight brightness (+5%, lower, toggle-display, cycle)
qs ipc call osd trigger "⚡" "Turbo"       # Custom OSD toast notification
qs ipc call osd refreshRate 60Hz           # Display refresh rate toast
qs ipc call keepawake toggle               # Toggle idle inhibitor & bar amber indicator

# ── Snipping Tool & Clipboard Shelf ──────────────────────────────────────────
qs ipc call snipping toggle                # Open interactive Windows-style snipping HUD
qs ipc call snipping mode rect             # Mode: rect | window | full
qs ipc call clipboard showScreenshots      # Stages: showScreenshots | showText | showFiles
qs ipc call clipboard closeAtOnce          # Dismiss ClipBar immediately

# ── Launcher, Power, Theme, Media & Notifications ────────────────────────────
qs ipc call launcher toggle                # Toggle Spotlight launcher
qs ipc call media toggle                   # Toggle expanded Media Island card
qs ipc call powermenu toggle               # Open Session menu (supports lk/lo/rt/po chords)
qs ipc call themeswitcher toggle           # Open Theme carousel
qs ipc call wallpaperswitcher toggle       # Open Wallpaper carousel
qs ipc call theme toggleHyprglass        # Toggle HyprGlass optical shader integration
qs ipc call theme toggleBlur               # Toggle dual-kawase compositor blur
qs ipc call theme reload                   # Reload theme colors & active wallpaper palette
qs ipc call notifications toggleDnd        # Toggle Do Not Disturb (history | dismissAll | state)
```

---

## 📁 Repository Structure

```
~/.config/quickshell/
├── shell.qml                         # Shell root & service composition
├── AGENTS.md                         # Engineering standards & autonomous verification protocol
├── bar/
│   └── Bar.qml                       # 4-mode, 4-edge status bar with locked compact geometry
├── components/
│   ├── BarButton.qml                 # Fixed/auto bar item with borderless glass hover wash
│   ├── GhostIconButton.qml           # Circular micro icon button
│   ├── GlassButton.qml               # General-purpose glass action button
│   ├── GlassCircularGauge.qml        # Arc gauge indicator
│   ├── GlassPanel.qml                # Master Mornye Liquid Glass surface primitive
│   ├── GlassSelectionPill.qml        # TapGlide selection indicator pill
│   ├── GlassWaveRibbon.qml           # Audio-reactive waveform ribbon
│   ├── HoldConfirmButton.qml         # Safety fill-and-drain confirmation button
│   ├── LiquidHeartButton.qml         # Canvas sloshing glass heart favorite toggle
│   ├── LyricProgressText.qml         # Inside-glyph dual-palette playback color sweep
│   ├── MagneticField.qml             # Cursor attraction + inner label parallax helper
│   ├── PopupCard.qml                 # Origin-aware floating popup card & hover grace
│   ├── PowerConfirmDialog.qml        # Magnetic confirmation modal for destructive session actions
│   ├── ProgressPillButton.qml        # Morphing button-to-progress-bar control
│   ├── ShellSurface.qml              # Reusable LayerShell surface wrapper
│   ├── SkeletonShimmerRow.qml        # Shimmer-unveiling loading placeholder rows
│   ├── Slider.qml                    # Tactile glass slider
│   ├── TapGlide.qml                  # Front-leading / trailing-catch-up pill physics engine
│   ├── ToggleSwitch.qml              # Squash-and-land toggle switch
│   └── VelocityDragBubble.qml        # Drag velocity tilting readout bubble
├── widgets/
│   ├── AudioWidget.qml               # PipeWire mixer + velocity-tilted volume sliders
│   ├── BatteryWidget.qml             # Fixed-width battery telemetry & UPower diagnostics
│   ├── BluetoothWidget.qml           # Fixed-width BlueZ bar control, hold-forget, & scan shimmer
│   ├── ClockWidget.qml               # Dead-centered tabular clock & year-progress calendar
│   ├── ControlCenterWidget.qml       # TapGlide governor, CPU sparkline, Keep Awake, DND, Snip
│   ├── KittyWaveOverlay.qml          # Terminal-backed GPU audio visualizer overlay
│   ├── MediaController.qml           # MPRIS player selector & album palette extractor
│   ├── MediaIslandPopup.qml          # Origin-aware hover island with scrubbed timestamps
│   ├── MonitorWidget.qml             # Brightness slider (velocity-tilted) & text size scaler
│   ├── NetworkWidget.qml             # Network telemetry, QR share, progress connect, & scan shimmer
│   ├── NowBarPill.qml                # Width-capped borderless now-playing bar title sweep
│   └── WorkspacesWidget.qml          # Hyprland workspace indicator & wheel switcher
├── clipboard/
│   ├── ClipboardDrawer.qml           # 3-stage pull-down shelf with Search Expand & Hold Clear
│   ├── ClipboardFileRow.qml          # File staging row with LiquidHeart pin & DnD
│   ├── ClipboardImageCard.qml        # Screenshot card with Swappy edit, DnD & LiquidHeart pin
│   └── ClipboardTextRow.qml          # Snippet row with syntax/color chips & LiquidHeart pin
├── snipping/
│   └── SnippingOverlay.qml           # Windows-style interactive region/window/full capture HUD
├── launcher/
│   ├── AppLauncher.qml               # 4-mode Spotlight launcher (Apps, Run, Files, Windows)
│   └── LauncherModel.js              # Desktop entry & search index helper
├── powermenu/
│   └── PowerMenu.qml                 # Session (lk/lo/rt/po), Theme & Wallpaper unified carousel
├── polkit/
│   ├── Polkit.qml                    # Translucent Wayland polkit authentication dialog
│   └── PolkitModel.js                # PAM prompt formatting helpers
├── notifications/
│   ├── Notifications.qml             # Notification manager, history persistence & DND IPC
│   ├── NotificationCard.qml          # Floating toast & executive screenshot preview card
│   └── NotificationLogic.js          # Snapshot & timeout queue logic
├── osd/
│   ├── Osd.qml                       # Translucent squircle shortcut OSD
│   ├── OsdService.qml                # Rate-limited volume/brightness/lock OSD queue
│   ├── OsdModel.js                   # OSD state mapping
│   └── BluetoothOsd.qml              # Debounced BlueZ connect/disconnect toast watcher
├── services/                         # Direct D-Bus, PipeWire, Hyprland, UPower & sysfs integrations
├── theme/                            # Theme, Appearance, Fonts, Icons, colors.toml & qmldir
├── docs/
│   ├── BAR_SPECIFICATION.md          # Bar design & optical behavior spec
│   └── ROLLBACK.md                   # Complete changelog and single-command rollback history
├── src/
│   ├── qdeck-audio-sync.c            # PipeWire autocorrelation BPM & spectrum monitor
│   ├── qdeck-audit-daemon.py         # Background application focus/window activity auditor
│   ├── qdeck-clipboard.py            # Wayland clipboard watcher, pinner & Lanczos thumbnailer
│   ├── qdeck-lockstate-monitor.c     # 0.0% CPU sysfs LED/lock-state watcher
│   ├── qdeck-snip.py                 # Capture, annotation & OCR backend for SnippingOverlay
│   ├── qdeck-wallpaper               # Wallpaper switcher + bloom orchestration
│   ├── qdeck-wallpaper-palette.py    # HSV perceptual palette extractor
│   └── qdeck-wallpaper-thumbs.py     # Cached wallpaper thumbnail generator
└── scripts/
    ├── ralph                         # Autonomous Ralph Loop runner
    ├── ralph-stop-hook.py            # Verification stop-hook controller
    └── verify.sh                     # QML syntax & validation gate
```

---

## ⚡ Performance Standards

- **Zero Mock Data**: Bound directly to live PipeWire, BlueZ, NetworkManager, UPower, sysfs, and Hyprland sockets.
- **Event-Driven & Gated Work**:
  - `ClipboardDrawer` gates array filtering (`imageItems`, `textItems`, `fileItems`) strictly to visible active stage so closed drawers allocate zero filtered arrays.
  - `NetworkService` relies passively on `nmcli monitor` when idle/disconnected rather than running background scans.
  - Motion primitives (`SkeletonShimmerRow`, `ProgressPillButton`, `VelocityDragBubble`, `LiquidHeartButton`) halt all timers and canvas paints completely when idle or unmapped.
  - `qdeck-lockstate-monitor` and `qdeck-audit-daemon` operate at ~`0.0%` background CPU.
- **Autonomous Quality Gate**: Validated via `./scripts/verify.sh --all`, `qmlformat`, and live `qs log` verification.

---

## 📜 License & Credits

- Built with [QuickShell](https://quickshell.org/) and [Hyprland](https://hyprland.org/).
- Inspired by the foundational architecture of **qdeck** and Apple's visionOS/macOS Liquid Glass visual design language.
