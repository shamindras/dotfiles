# tmux Configuration

## Overview
tmux multiplexer config managing sessions, windows, and panes. WezTerm
serves as the input layer — CMD shortcuts are translated into tmux prefix
sequences via WezTerm's `tmux()` / `tmux_shift()` helpers.

Docs: https://man7.org/linux/man-pages/man1/tmux.1.html
Installed version: tmux 3.7b (verified 2026-07-18)

## File Structure

| File | Purpose |
|------|---------|
| `tmux.conf` | Entry point — sources all modules in order |
| `options.conf` | Terminal, prefix, and core settings |
| `keybindings.conf` | Custom keybindings (splits, navigation, copy, utils) |
| `theme.conf` | Catppuccin v2 options + status bar + pane borders |
| `plugins.conf` | TPM plugin declarations + plugin options + `run tpm` + post-run style overrides |
| `.gitignore` | Ignores `plugins/` (hides TPM symlink from git) |

Source order in `tmux.conf`: options → keybindings → theme → plugins.
Theme sets `@catppuccin_*` variables before TPM runs; status format strings
use `#{E:...}` lazy expansion so they resolve at render time.

## Plugin System

### TPM setup

| Component | Location | Tracked in git? |
|-----------|----------|-----------------|
| TPM itself | `submods/plugins/tpm` | Yes (submodule ref) |
| TPM symlink | `~/.config/tmux/plugins/tpm` | No (dotbot symlink) |
| Other plugins | `~/.local/share/tmux/plugins/<plugin>/` | No (TPM managed) |

`TMUX_PLUGIN_MANAGER_PATH` is set in `config/zsh/conf.d/00-z1-env-vars-xdg.zsh`
to `$XDG_DATA_HOME/tmux/plugins` — TPM installs all non-TPM plugins there.

`./install` initialises the TPM submodule alongside dotbot, then the tmux
unit's setup step runs TPM's `install_plugins`. That step has no guard: if
TPM is missing it fails and shows in the install's failure list, rather than
silently leaving catppuccin uninstalled.

### Plugin list

| Plugin | Purpose |
|--------|---------|
| `tmux-plugins/tmux-sensible` | Universal baseline defaults |
| `tmux-plugins/tmux-yank` | System clipboard integration |
| `catppuccin/tmux#v2.1.3` | Catppuccin mocha theme (version-pinned) |
| `wfxr/tmux-fzf-url` | Open URLs from scrollback via fzf |

Session persistence is deliberately NOT plugin-based: sesh (`config/sesh/`)
is the single source of truth for session layouts. tmux-resurrect/continuum
were removed 2026-07 — see `config/sesh/CLAUDE.md` § Workflow Guide for the
recovery model (attach vs `sesh-reset`).

TPM itself is managed as a git submodule — do NOT declare it as `@plugin`.

### Day-to-day plugin management
- `prefix + I` — install new plugins
- `prefix + U` — update all plugins
- `prefix + alt + u` — uninstall removed plugins
- Full reinstall: `~/.config/tmux/plugins/tpm/bin/install_plugins`

## Key Patterns

### Prefix
- **`C-a`** (remapped from default `C-b`)
- `C-a C-a` sends literal `C-a` to the shell

### Vim-aware pane navigation
Root-table bindings (no prefix needed). Uses `if-shell` with a `ps` regex
to detect vim/nvim/fzf in the active pane:
- `C-h` / `C-j` / `C-k` / `C-l` — select pane or forward to vim
- Regex handles `.nvim`, NixOS `-wrapped` binaries
- Neovim side handled by `smart-splits.nvim` (`config/nvim/lua/shamindras/plugins/smart-splits.lua`)

### Single-key bindings (after prefix)

Update both this table and
[`config/wezterm/keybindings-reference.md`](../wezterm/keybindings-reference.md)
when bindings change in `keybindings.conf`.

| Key          | Action                                             |
|--------------|----------------------------------------------------|
| `\|`         | Split pane horizontally (preserves cwd)            |
| `-`          | Split pane vertically (preserves cwd)              |
| `c`          | New window after current (preserves cwd)           |
| `x`          | Kill pane (no confirmation)                        |
| `&`          | Kill window (with confirmation)                    |
| `z`          | Toggle zoom                                        |
| `;`          | Last pane                                          |
| `C-o`        | Rotate panes                                       |
| `[` / `v`    | Enter copy mode                                    |
| `p`          | Previous window                                    |
| `n`          | Next window                                        |
| `a`          | Last window (toggle)                               |
| `1-9`        | Select window by number                            |
| `,`          | Rename window                                      |
| `<` / `>`    | Swap window left/right                             |
| `K`          | Clear pane and scrollback                          |
| `r`          | Reload tmux config (with message)                  |
| `M-h/j/k/l` | Vi-style pane resize (repeatable, 5-unit)          |
| `M-Arrow`    | Arrow-key pane resize — WezTerm passthrough target |

All bindings are explicitly defined in `keybindings.conf` — no reliance
on plugin defaults or tmux built-in defaults.

### Key tables

Tool launchers and session management use tmux key tables — two-key
sequences after prefix. This avoids colliding with tmux built-in defaults.

**O (Open) — tool launchers** (`prefix + O + <key>`):

| Key | Action                                                     |
|-----|------------------------------------------------------------|
| `g` | Lazygit popup (100x100%)                                   |
| `y` | Yazi window w/ preloaded tabs, Downloads active (incrementing: yazi, yazi-1…) via `~/.config/bin/yazi-tabs` |
| `i` | Items: switch to existing or create after current (tw-tui) |
| `b` | Btm in new window after current                            |
| `C` | Claude Code window (incrementing: claude, claude-1…)       |
| `c` | Claude Code in right split (50% width)                     |
| `u` | fzf-url picker                                             |
| `s` | Scratch note: new window running `~/.config/bin/scratch-new --open` (title prompt → nvim; window closes on `:q`; incrementing: scratch, scratch-1…) |

**N (Navigate) — session management** (`prefix + N + <key>`):

| Key | Action                                  |
|-----|-----------------------------------------|
| `s` | Sesh picker popup (alias / `#` / fuzzy) |
| `#` | Sesh picker popup, rows pre-numbered    |
| `d` | New session from curated dir (popup)    |
| `n` | New session                             |
| `k` | Kill session (with confirmation)        |
| `j` | Last session (toggle, via `sesh last`)  |
| `h` | Previous session                        |
| `l` | Next session                            |
| `e` | Rename session                          |

### Copy mode
- `prefix + v` enters copy mode
- `v` begins selection
- `y` copies to system clipboard (via tmux-yank)
- Mouse drag auto-copies (via tmux-yank)

### WezTerm CMD shortcut integration
WezTerm intercepts CMD+key and sends tmux prefix sequences. Single-key
bindings send `C-a` + key. Key-table bindings send `C-a` + table key +
action key (e.g., `C-a O g` for lazygit). Three modifier layers:
- **CMD** (L0): pane/window actions
- **CMD+SHIFT** (L1): modify/destructive/create variants
- **CMD+CTRL** (L2): session-scope operations

See [`config/wezterm/keybindings-reference.md`](../wezterm/keybindings-reference.md)
for the full CMD → tmux mapping. Update it when either side changes.

## Theme (Catppuccin v2 Mocha)

- Flavor: `mocha`
- Window style: rounded pills
- Window text: `#W` (window name only — no process icons)
- Active window: highlighted + `[Z]` text indicator when zoomed
- Status left: session name in rounded pill
- Status right: current directory basename
- Pane borders: magenta (active), brightblack (inactive)

### Message/prompt styles (tmux 3.7 workaround)

tmux 3.7 draws prompts and messages as a partial overlay on the status
line; styles need a `fill` colour to blank the rest of the bar (pre-3.7
behavior). Catppuccin v2.1.3 lacks `fill`, so the command prompt (e.g.
rename-window) rendered garbled — status pills showing through, input
overlapping the window tabs. `plugins.conf` re-sets `message-style` and
`message-command-style` after `run tpm` with `fill=#192330` (the WezTerm
nightfox background). The `fg` falls back to `#94e2d5` (mocha teal) when
catppuccin's `@thm_teal` is unset, so a missing theme never gives tmux an
invalid `fg=`. Remove once catppuccin/tmux#600 ships a fix; update the fill
hex if the WezTerm theme changes.

### Window naming and persistence

`@catppuccin_window_text` and `@catppuccin_window_current_text` are both set
to `#W` (the window name) in `theme.conf`. No process icons are used.

`automatic-rename on` is the global default (options.conf), so new windows
show the running command name until renamed. The `after-rename-window` hook
sets `automatic-rename off` for the specific window on any explicit rename
(`prefix+,`, `rename-window`, etc.), making the name persistent.

Active windows append ` [Z]` when zoomed.

## Theme Management

tmux themes are managed via TPM (Tmux Plugin Manager). The Catppuccin
theme is version-pinned in `plugins.conf`.

- **Set flavor**: edit `@catppuccin_flavor` in `theme.conf`
  (options: `latte`, `frappe`, `macchiato`, `mocha`)
- **Pin version**: use `#v<tag>` suffix in plugin declaration
  (e.g., `catppuccin/tmux#v2.1.3`)
- **Install/update**: `prefix+I` (install) / `prefix+U` (update)

## Development Notes
- Reload config: `prefix + r` (or `tmux source-file ~/.config/tmux/tmux.conf`)
- Debug options: `tmux show-options -g` / `tmux show-options -s`
- List bindings: `tmux list-keys`
- Check key conflicts: `tmux list-keys | grep <key>`
- URL picker: `prefix + u` (tmux-fzf-url default)
