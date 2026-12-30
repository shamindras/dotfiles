# bottom Configuration

- **Docs**: https://clementtsang.github.io/bottom/stable/
- **Installed version**: bottom 0.16.1 (verified 2026-12-30)

## Overview

bottom (btm) is a cross-platform process/system monitor. It replaces btop in
this setup — btop mutates its config on UI interactions, bottom does not.

## File Structure

| File          | Purpose                                            |
| ------------- | -------------------------------------------------- |
| `bottom.toml` | All config: flags, process columns, styles, layout |
| `CLAUDE.md`   | This file                                          |

## Config Sections

| Section       | Purpose                                    |
| ------------- | ------------------------------------------ |
| `[flags]`     | Runtime defaults (refresh rate, temp, etc.) |
| `[processes]` | Process widget defaults and columns         |
| `[styles.*]`  | Linkarzu color theme (inline, no ext files) |
| `[[row]]`     | Layout: processes only (full screen)        |

## Theme Management

bottom uses inline hex colors under `[styles]` subsections in `bottom.toml`.
No external theme files or import system.

- **Change theme**: replace hex values in `[styles.*]` sections
- Catppuccin themes available at https://github.com/catppuccin/bottom

## Key Bindings (built-in, not configurable)

| Key        | Action                     |
| ---------- | -------------------------- |
| `q`        | Quit                       |
| `e`        | Toggle expanded widget     |
| `j/k`      | Navigate up/down in tables |
| `h/l`      | Navigate left/right        |
| `gg` / `G` | Jump to first/last entry   |
| `/`        | Search processes           |
| `m`        | Sort by memory             |
| `c`        | Sort by CPU                |
| `p`        | Sort by PID                |
| `n`        | Sort by name               |
| `t`        | Toggle tree mode           |
| `Tab`      | Toggle group-by-name       |
| `d+d`      | Kill selected process      |
| `?`        | Help menu                  |

## Development Notes

- No check-only mode: `btm` prints deprecation warnings and TOML parse
  errors on start-up, so run it once after a change or a brew upgrade.
  Unknown keys under `[flags]` are ignored silently.
- Deprecated `[flags]` options are listed in the default config bottom
  writes with `btm -C <new-path>`; prefer the per-widget sections
  (e.g. `[processes]`).
- Config is NOT mutated by runtime UI interactions (safe for VCS)
- No shell alias — invoke directly as `btm` or via `CMD+B` tmux popup
