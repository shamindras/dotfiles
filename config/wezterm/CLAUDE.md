# WezTerm Configuration

## Overview
WezTerm terminal emulator config using Lua. Modular architecture with
registry-based theme/font selection. WezTerm serves as the GPU-accelerated
renderer and input translator — all multiplexing (panes, windows, sessions)
is handled by tmux. CMD shortcuts are intercepted by WezTerm and translated
into tmux prefix sequences.

Docs: https://wezfurlong.org/wezterm/config/files.html
Installed version: wezterm 20240203-110809-5046fc22 (verified 2026-02-22)

## Architecture

### Files
- `wezterm.lua` — Entry point. Chains module `.setup(config)` calls.
- `utils/appearance.lua` — Fonts, themes, opacity, window decorations.
  Contains `active` registry table and `font_library`/`theme_library` lookups.
- `utils/core.lua` — Shell, PATH (for direct command spawns), and
  `check_for_updates = false` (Homebrew upgrades WezTerm; no GitHub check).
- `utils/keybindings.lua` — All key/mouse bindings. Uses `tmux()` and
  `tmux_shift()` helpers to translate CMD shortcuts into tmux prefix sequences.

### Key Patterns
- **Module pattern**: Each module exports `M.setup(config)`, mutates and
  returns config. Main file chains them.
- **Registry pattern** (appearance.lua): The `active` table is the single
  source of truth. Libraries below define options. To change theme/font,
  edit ONLY the `active` table.
- **tmux passthrough**: `tmux(key, tmux_key)` sends `C-a` (tmux prefix)
  followed by `tmux_key` when `CMD+key` is pressed. `tmux_shift()` does
  the same for `CMD+SHIFT+key`. `tmux_ctrl()` does the same for
  `CMD+CTRL+key`. WezTerm never manages panes or tabs — tmux handles
  all multiplexing. Full binding reference: [`keybindings-reference.md`](keybindings-reference.md)
  — update it whenever bindings change in `utils/keybindings.lua`.
- **Ghostty mirror**: `config/ghostty/config` copies the appearance values
  in `active` (theme, font, size, opacity, padding) and every `CMD` binding
  as a `keybind = super+<key>=text:<bytes>` line. Change both together.
- **Dark/light detection**: `depending_on_appearance()` handles both string
  and boolean API returns from `wezterm.gui.get_appearance()`.

### Conventions

- **Lua conventions**: see `.claude/conventions/lua.md` (fold markers, stylua, module pattern)
- Formatting: stylua (2-space indent, single quotes)
- Tab bar: intentionally disabled
- Modifier convention: CMD (L0) for pane/window actions, CMD+SHIFT (L1) for
  modify/destructive/create variants, CMD+CTRL (L2) for session-scope operations

## Workspace Assignment

WezTerm is assigned to **workspace W** in aerospace (`aerospace.toml`
`on-window-detected` rule). Ghostty remains on workspace T.

If changing the workspace letter, update these locations to stay in sync:
- `config/aerospace/aerospace.toml`: `move-node-to-workspace W` rule for
  `com.github.wez.wezterm`
- `manifest.json` app blocks (via `config/hammerspoon/apps.lua`): quit
  targets with `quit_workspace` W, and the Ghostty quit fallback
  (`quit_check` @occupied, `quit_fallback` W) that lands on WezTerm's
  workspace when workspace B is empty
- `config/hammerspoon/actions.lua`: the QuickTime quit extra
  (`--fallback W`) and `claude.lua` (last instance returns to W)

Quitting WezTerm (leader `RCmd → q → w`) lands on workspace B (the
browsers: Firefox, Chrome, Zen) when B has a window, else on Ghostty's
workspace T (`quit_workspace` B, `quit_check` @occupied, `quit_fallback` T
in the wezterm app block).

## Theme Management

wezterm ships a large built-in color scheme registry — no external files
needed.

- **Set theme**: edit `active.theme` in `utils/appearance.lua` (theme
  library table maps short keys to wezterm scheme names)
- **tmux coupling**: `config/tmux/plugins.conf` fills the tmux message
  line with the nightfox background hex (`#192330`) so prompts blend into
  the terminal — update that fill when changing the theme here
- **Browse schemes**: https://wezfurlong.org/wezterm/colorschemes/index.html
- **Dark/light auto-switch**: handled by `depending_on_appearance()` helper

## Development Notes
- **Rendering**: `max_fps=120` (ProMotion), `animation_fps=1`, cursor blink
  disabled. These minimize input-to-pixel latency.
- Changes apply on save (no restart needed)
- Debug with `wezterm.log_info()`, view in debug overlay (CTRL+SHIFT+L)
- Format with: `just stylua_config`
- Test in isolation: `wezterm --config-file /path/to/wezterm.lua`
