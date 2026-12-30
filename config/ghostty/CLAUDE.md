# Ghostty Configuration

- **Docs**: https://ghostty.org/docs
- **Installed version**: Ghostty 1.4.0 (verified 2026-12-21)

## Overview

Ghostty is a GPU-accelerated terminal emulator, kept as a drop-in
alternative to wezterm: same look and the same `CMD` shortcuts. tmux does
all multiplexing; Ghostty's own tabs and splits are not used. Assigned to
workspace T in aerospace (wezterm is on W).

## File Structure

| File     | Purpose                                   |
| -------- | ----------------------------------------- |
| `config` | Single config file (shell-comment syntax) |

## Alignment with wezterm

`config/wezterm` is the source of truth; change both together.

| Setting       | wezterm (`utils/appearance.lua`)       | Ghostty (`config`)                                |
| ------------- | -------------------------------------- | ------------------------------------------------- |
| Theme         | `active.theme = 'nightfox'`            | `theme = Nightfox`                                |
| Font          | Victor Mono 16, JetBrainsMono fallback | `font-family` twice (second is fallback), size 16 |
| Opacity       | `active.opacity = 1`                   | `background-opacity = 1`                          |
| Padding       | all sides 0                            | `window-padding-x/y = 0`                          |
| Title bar     | `window_decorations = 'RESIZE'`        | `macos-titlebar-style = hidden`                   |
| Close prompt  | `NeverPrompt`                          | `confirm-close-surface = false`                   |
| Cursor        | `SteadyBlock`, no blink                | `cursor-style = block`, `cursor-style-blink = false` |

Ghostty-only: `maximize = true`, `window-save-state = always`,
`macos-window-shadow = false`, inverted cursor colours
(`cursor-color = cell-foreground`, `cursor-text = cell-background`).

## Key Settings

- **Title**: fixed "Ghostty" (security: disables arbitrary title sequences)
- **Updates**: `auto-update = off` (Homebrew upgrades Ghostty; no update check)
- **Shell integration**: `zsh` with `no-cursor,sudo,title` features
- **Clipboard**: read and write allowed without prompting
- **Option key**: `macos-option-as-alt = true`

## Keybindings

Every `CMD` shortcut in `config/wezterm/utils/keybindings.lua` has a
matching `keybind = super+<key>=text:<bytes>` line that sends the tmux
prefix `C-a` (`\x01`) followed by the tmux key. The full table lives in
`config/wezterm/keybindings-reference.md` and applies to both terminals.

- **Byte spellings**: `\x01` = `C-a`, `\x0f` = `C-o`, `\x1b[1;3D` (`C`/`A`/`B`)
  = `M-Left` (`Right`/`Up`/`Down`), `\x23` = `#` (a literal `#` is avoided)
- **Key tables**: `CMD+K` sends `\x01Ns` (prefix, `N` table, `s`) in one
  write; wezterm sends the same keys with a 10 ms pause
- **Digits**: both `super+1` and `super+digit_1` are bound, because Ghostty
  binds both forms to its own tabs by default
- **Native**: `CMD+SHIFT+N` = `new_window` (inherits the working directory)
- **Replaced defaults**: `CMD+C` no longer copies (it opens the Claude Code
  window, as in wezterm); copy with tmux copy mode. `CMD+V` still pastes
- **Not mirrored**: wezterm's disabled `ALT+Enter` (Ghostty has no default
  binding there)

When a binding changes in wezterm, update `utils/keybindings.lua`,
`keybindings-reference.md` and the matching `keybind` line here.

## Cross-Tool References

- Assigned to workspace T in **aerospace**
- Launched/quit via the **Hammerspoon leader**
- **zsh** overrides `TERM` to `xterm-256color` under Ghostty
  (`config/zsh/conf.d/01-z1-env-vars-gen.zsh`); tmux's RGB and hyperlink
  overrides key off that name
- **tmux** fills its message line with the nightfox background
  (`config/tmux/plugins.conf`) — update it if the theme changes

## Theme Management

Ghostty ships built-in themes — no external files needed.

- **Set theme**: edit `theme = <name>` in `config` (supports dual-mode:
  `light:<name>,dark:<name>`)
- **Theme names**: Title Case with spaces, unquoted (`Catppuccin Mocha`);
  the old kebab-case names (`catppuccin-mocha`) no longer resolve
- **List themes**: `/Applications/Ghostty.app/Contents/MacOS/ghostty +list-themes`
  or https://ghostty.org/docs/config/reference#theme

## Development Notes

- The `ghostty` binary is not on `PATH`; use
  `/Applications/Ghostty.app/Contents/MacOS/ghostty`
- **Validate**: `ghostty +validate-config` exits non-zero on an unknown
  theme or option
- **Resolved config**: `ghostty +show-config` prints every non-default
  value, including the final `keybind` set
- **Option reference for the installed version**:
  `ghostty +show-config --default --docs`
- **Renamed since 1.1**: `bold-is-bright` → `bold-color = bright`,
  `cursor-invert-fg-bg` → `cursor-color`/`cursor-text`, oversized
  `window-width/height` → `maximize = true`
- Reload: `CMD+SHIFT+,` or automatic on file change
