# Yazi Configuration

- **Docs**: https://yazi-rs.github.io/docs/configuration/overview/
- **Installed version**: Yazi 26.9.1 (verified 2026-09-09)

## Overview

Terminal file manager with vim-style keybindings. Three-panel layout
(parent/current/preview) with Catppuccin Mocha color theme. Community
plugins and flavors are managed exclusively via `ya pkg` (yazi's
built-in package manager, stable since v25.5.28). One hand-rolled
local plugin lives alongside the ya pkg-managed ones.

## File Structure

| Path                              | Purpose                                                        |
| --------------------------------- | -------------------------------------------------------------- |
| `yazi.toml`                       | Main config — only non-default `[mgr]`, openers, previewers    |
| `keymap.toml`                     | `prepend_keymap` only — yazi merges with its preset            |
| `theme.toml`                      | Flavor selection (`dark`/`light` slots) + `[icon]` overrides   |
| `init.lua`                        | Startup hook — reads `YAZI_STARTUP_TABS` env var (see below)   |
| `package.toml`                    | Pinned plugin + flavor revisions (committed for reproducibility)|
| `flavors/*.yazi/`                 | Deployed flavors (managed by `ya pkg`)                         |
| `plugins/*.yazi/`                 | Deployed plugins (managed by `ya pkg`)                         |
| `plugins/flavor-picker.yazi/`     | Hand-rolled local plugin — committed, NOT in `package.toml`    |

## Key Settings (yazi.toml)

- **Panel ratio**: `[1, 3, 2]` (parent, current, preview)
- **Sort**: by modification time, reversed (newest first)
- **Show hidden files**: always enabled
- **Linemode**: `size_and_mtime` (custom, defined in `init.lua`) — renders
  `<size>  <mm/dd HH:MM>` for files, `<mm/dd HH:MM>` for directories.
  Yazi preset `m*` prefix (`ms`, `mt`, `mb`, `mp`, `mo`, `mn`) still cycles
  through built-in linemodes mid-session; relaunch resets to this default.
  The sort keys `,m` `,M` `,s` `,S` are overridden in `keymap.toml` to keep
  `size_and_mtime` (the preset switches them to the single-column `mtime` /
  `size` linemodes), and `,b` `,B` use `size_and_btime`, so the size column
  survives every sort change.
- **Preview render budget**: `[preview]` `max_width = 1000`,
  `max_height = 1000` (defaults are 600x900; 1600x2400 overflowed the
  pane and rendered slowly, 1000x1500 filled nearly full pane height —
  1000px height keeps portrait pages under half the pane vertically).
  Raised from defaults because yazi ≥26.8.15
  emits raw sixel inside tmux (workaround for tmux 3.7b passthrough
  breakage), and sixel pixels map 1:1 to physical pixels — no terminal
  upscaling — so default-size renders look thin on a 4K display. Changing
  these requires `ya cache clear` (cached JPEGs keep the old size).
- **Previewers**: djvu-view for `.djvu`/`.djv`, ouch for archive mimes
- **Openers**: `play` (VLC + mediainfo) for media; `preview` (macOS Preview)
  attached to `application/pdf` via `[open].prepend_rules` so it appears
  only in the `O` interactive chooser for PDFs (default `o` still goes to
  Skim via system `open`); `*.{m3u,m3u8}` playlists route to `play` by
  URL glob (VLC is its first macOS entry, so `o` opens them in VLC) —
  glob rather than mime because m3u is often sniffed as `text/*`
- **Opener file interpolation**: yazi ≥26.8.15 substitutes files into
  `run` strings via %-codes (`%s` all selected, `%s1` first selected,
  `%h` hovered, `%d1` dirname, uppercase variants for logical URLs) and
  shell-escapes them itself — do NOT quote them. The old `"$@"`/`"$1"`
  positional style silently receives no arguments (`sh -c` is spawned
  with no args), so commands like `open -a Preview "$@"` launch the app
  with no file.

## Theme

- **Dark flavor**: `catppuccin-mocha` (default)
- **Light flavor**: `catppuccin-latte`
- Yazi honors macOS Appearance automatically — dark/light slot is chosen
  at launch; **theme.toml is NOT live-reloaded**, any flavor change
  requires relaunching yazi.
- **Icon overrides**: `[icon] prepend_exts` in `theme.toml` gives `.djvu` /
  `.djv` a closed blue book (nf-fa-book, `#519aba`), distinct from the open
  orange book of epub/mobi; yazi's preset has no DjVu icon. Add further per-extension icons there.

### Flavor picker (hand-rolled plugin)

Keybind `F` launches `plugins/flavor-picker.yazi/main.lua`:

1. fzf picks a flavor from `~/.config/yazi/flavors/*.yazi`
2. fzf picks a slot: `dark`, `light`, or `both`
3. `theme.toml` is atomically rewritten — only the `dark` / `light` lines
   change, so the `[icon]` overrides survive
4. `ya.emit("quit", {})` exits yazi; the zsh `y` wrapper relaunches
   with cwd preserved, and the new flavor renders on restart

## Installed plugins (ya pkg)

| Plugin                              | Purpose                                       | Keybind         |
| ----------------------------------- | --------------------------------------------- | --------------- |
| `Shallow-Seek/djvu-view`            | DjVu inline preview (needs `djvulibre` brew)  | auto (previewer)|
| `ndtoan96/ouch`                     | Archive preview + compress/decompress         | `C` (compress)  |
| `dedukun/relative-motions`          | Vim count motions (`3j`, `5dd`, `10gg`, …)    | digits `1`–`9`  |
| `MasouShizuka/close-and-restore-tab`| Close-tab w/ history; restore last closed tab | `<C-c>` / `T`   |

## Hand-rolled local plugins (committed, NOT in `package.toml`)

| Plugin                  | Purpose                                                       | Keybind   |
| ----------------------- | ------------------------------------------------------------- | --------- |
| `flavor-picker`         | fzf-based flavor picker; rewrites `theme.toml` and quits yazi | `F`       |
| `smart-archive-enter`   | dirs = enter; archives = `unar -d` extract + auto-cd; files = open | `<Enter>` |

## Installed flavors (15 total, ya pkg)

Catppuccin (mocha, latte, frappe, macchiato), Dracula, Tokyo Night,
Kanagawa (default, lotus), Gruvbox (dark, material),
Everforest Medium, Rosé Pine (default, moon, dawn), Nord.

## Keybindings (custom only — preset bindings from yazi defaults still apply)

| Key         | Action                                                           |
| ----------- | ---------------------------------------------------------------- |
| `z`         | Jump to directory via zoxide plugin                              |
| `Z`         | Jump to file/dir via fzf plugin                                  |
| `F`         | Flavor picker (fzf-based, auto-quits for relaunch)               |
| `<Enter>`   | smart-archive-enter (dir = enter, archive = extract+cd, file = open) |
| `C`         | Compress selection with ouch                                     |
| `<C-c>`     | Close current tab via close-and-restore-tab (history-aware, focus-left) |
| `T`         | Restore last closed tab (close-and-restore-tab)                  |
| `1`–`9`     | Count prefix for relative-motions (was tab switch in defaults)   |
| `g1`–`g9`   | Switch to tab N (replaces default `1`–`9`)                       |
| `R` `w`     | Wash cwd — recursive junk cleanup via `zsh -ic wash`             |
| `R` `c`     | Clean cwd — top level only via `zsh -ic 'wash --current'`        |

All other keybindings are yazi's preset defaults (see `~` help overlay).

### Run-scripts family (`R`)

Two-key chords for running zsh helpers on yazi's cwd (the shell's working
directory is set to the active tab's directory). Commands are wrapped in
`zsh -ic` because yazi's `shell` runs plain `sh -c`, which cannot see zsh
autoload functions or aliases. Commands run immediately on the second
keypress (no confirm prompt) as silent background tasks; yazi's filesystem
watcher refreshes the listing, and output is inspectable in the task
view (`w`).

## Package management (ya pkg)

`ya pkg` is the canonical tool for adding, updating, and removing
community plugins and flavors. Do NOT vendor files manually.

- **Add**: `ya pkg add <owner>/<repo>` (single-flavor/plugin repo) or
  `<owner>/<repo>:<subdir>` (multi-flavor repo like `yazi-rs/flavors`)
- **List**: `ya pkg list` (or `just yazi_plugins_list`)
- **Upgrade all**: `ya pkg upgrade` (or `just yazi_plugins_upgrade`)
- **Install from package.toml**: `ya pkg install`
  (or `just yazi_plugins_install` — runs idempotently during `./install`)
- **Remove**: `ya pkg delete <id>`
- **Clear cache**: `ya cache clear` (or `just yazi_clear_cache`) —
  `yazi --clear-cache` is deprecated as of 26.8.15 and no longer clears

`package.toml` tracks every installed package with a pinned revision
and content hash — commit this file to keep state reproducible.

## Cross-Tool References

- **fzf**: keybind `Z` for directory jump; also used by flavor-picker
- **zoxide**: keybind `z` for smart cd
- **ripgrep/fd**: search integration
- **djvulibre**: brew package — `djvu-view` calls `ddjvu`
- **ouch**: brew package — CLI for compress/decompress
- **unar**: brew package — backend for `smart-archive-enter`, invoked
  with `-d` (always wrap) `-r` (rename on collision) `-o <cwd>`
- **zsh**: `y` wrapper function preserves cwd on exit (also re-entry
  point after `F` flavor-picker quits yazi); `yt` launches with preloaded
  tabs via `~/.config/bin/yazi-tabs`; `wash` autoload function
  invoked by the `R` run-scripts family via `zsh -ic`
- **tmux**: `prefix O y` launches yazi with preloaded tabs (Downloads
  active) via `~/.config/bin/yazi-tabs`
- **wezterm**: `CMD+Y` launches yazi (same tabbed launcher via tmux)

## Startup hook (`init.lua`)

`init.lua` runs at yazi startup and reads two env vars to optionally
preload tabs:

| Env var             | Purpose                                                          |
| ------------------- | ---------------------------------------------------------------- |
| `YAZI_STARTUP_TABS` | Colon-separated absolute paths; one extra tab created per path   |
| `YAZI_ACTIVE_TAB`   | 0-based index of the tab to activate after creation (default 0)  |

The initial tab (index 0) is the launch cwd. Extra tabs from
`YAZI_STARTUP_TABS` are appended in order. Paths must not contain `:`.

Producer: `~/.config/bin/yazi-tabs` (`config/bin/yazi-tabs`) — the single
launcher holding the curated tab set (Documents, Downloads, books
library incl. ebooks) and
name/index resolution. It is invoked by the zsh `yt` function, the tmux
`prefix O y` binding, and sesh's `sesh_window_yazi_tabs` helper, so every
entry point gets the same tabs without manual `cd`-ing. Run
`yazi-tabs --help` for the interface.

## Image previews inside tmux

Yazi asks the outer terminal (WezTerm) for its image support once, at
launch, through tmux passthrough. tmux delivers the reply only to the
focused pane of the window the client is displaying, so a yazi started in
a background window detects nothing and falls back to chafa for its whole
lifetime (`failed to spawn chafa` in the preview pane; chafa is not
installed). Verified on tmux 3.8a + yazi 26.9.1; upstream tmux does not
support replies to passthrough queries (tmux/tmux#5530).

- **Guard**: the zsh `yt` function polls every 0.2s until its pane is
  visible and focused, then launches. Sesh windows therefore start yazi on
  first visit. `Ctrl-C` cancels the wait.
- **Check**: run `ya env` in the pane in question — `Drivers.matches`
  should say `Sixel`, not `Chafa`. Do not judge from a detached window.
- **Recover a stuck instance**: quit yazi and relaunch it while looking
  at it.

## Development Notes

- **Reload caveat**: yazi merges its preset keymap with user
  `prepend_keymap`. Adding `[mgr].keymap` (as opposed to
  `prepend_keymap`) would REPLACE the preset — don't.
- **theme.toml NOT live-reloaded**: flavor switch requires yazi restart.
  This is why the flavor-picker emits `quit`.
- **keymap.toml NOT live-reloaded**: keybinding changes require
  relaunching yazi (no cache clear needed).
- **Schema**: https://yazi-rs.github.io/schemas/yazi.json
- **Help overlay**: press `~` in yazi
- Nvim autocmd clears yazi cache on `yazi.toml` save.
