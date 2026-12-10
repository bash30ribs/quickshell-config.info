# Configuration Change & Rollback Log

This file tracks all system, compositor, and shell changes applied outside or alongside this repository, with exact pre-change snapshots and step-by-step rollback instructions.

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
