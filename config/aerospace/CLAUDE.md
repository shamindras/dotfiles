# AeroSpace Configuration

- **Docs**: https://nikitabobko.github.io/AeroSpace/
- **Installed version**: aerospace 0.22.1-Beta (verified 2026-12-13)

## Overview

AeroSpace is a tiling window manager for macOS. This config uses accordion
layout with Alt-based keybindings and maps 40+ apps to named workspaces.

## File Structure

| File             | Purpose                              |
| ---------------- | ------------------------------------ |
| `aerospace.toml` | Single monolithic config file        |

## Key Settings

- **Default layout**: `accordion` (not `tiles`), 0 padding
- **Gaps**: per-monitor outer top gap — 0 for built-in, 30px for external
  (leaves room for sketchybar)
- **Mouse**: follows focus on monitor change, `move-mouse window-lazy-center`
- **Startup**: `borders` and `sketchybar` are managed as brew services
  (launchd), not by AeroSpace. `after-startup-command` only pre-launches
  Claude Desktop in the background (`open -g`) so workspace `C` is populated
  at login; it runs on every AeroSpace start, never on `reload-config`.
  `after-login-command` is deprecated since 0.19.0 and must stay empty.
  AeroSpace also registers the workspace-change trigger for sketchybar via
  `exec-on-workspace-change`
- **Restart after an upgrade**: a cask upgrade replaces `AeroSpace.app` but
  the old server keeps running, and every `aerospace` call then warns that
  client and server versions differ. A stale server can stop tracking new
  windows (seen with a relaunched Firefox: not routed to `B`, not hidden on a
  workspace switch, no app name in sketchybar). `brew-update` restarts a
  stale server as its last step; by hand, run `asf` (restart and verify) or
  `asr` (reloads, and restarts only when stale). `just doctor` reports the
  mismatch
- **App routing**: `on-window-detected` rules are generated (not hand-written)
  from each unit's app block in `manifest.json` (`bundle_id`, `workspace`,
  `floating`). `aerospace.toml` here is the template: `manifest_render`
  rewrites the marked `BEGIN/END manifest: window rules` block with every
  profile's apps, and writes `generated/<profile>/aerospace/aerospace.toml`
  with only that profile's apps, which install links as `~/.config/aerospace`.
  Edit `manifest.json` for rules and this file for everything else, then run
  `just manifest_render`; `just manifest_check` fails on hand edits inside the
  block. `floating: true` always floats an app, `false` always tiles it, and
  leaving it out lets AeroSpace decide. NordVPN is `false`: AeroSpace floated
  its window, and fullscreen on a floating window is a one-off resize that is
  not kept. Rules match on app id only (38 today; a second Cisco rule that never
  fired was dropped)
  by `app-id`; system utils float
- **Keybindings**: Alt+hjkl (focus), Alt+Shift+hjkl (move), Alt+number/letter
  (workspace), service mode (`Alt+Shift+;`) for layout toggle and reload

## Cross-Tool References

- **sketchybar**: workspace display, top gap accommodation
- **borders**: window border rendering, launched on startup
- **wezterm**: assigned to workspace W
- **ghostty**: assigned to workspace T
- **vscode**: assigned to workspace S
- **claude desktop**: assigned to workspace C (leader `RCmd → o/q → c`,
  deep links under `RCmd → c`; a second instance from `RCmd → c → o` lands
  on `C` too, `Alt-h/l` cycle the accordion, `RCmd → c → q` quits one);
  Calendar moved to workspace 8 to free `C`
- **vlc**: assigned to workspace V. Needs VLC's native fullscreen
  (`scripts/setup/setup-vlc` sets it): VLC's default fullscreen is a
  borderless window AeroSpace does not manage, so it stays on top of
  whichever workspace you switch to
- **textedit**: assigned to workspace Q
- **opensuperwhisper**: assigned to workspace U
- **quicktime**: assigned to workspace 9 (iPad mirror window for Zoom
  screen sharing; opened via `config/bin/ipad-mirror`, leader `RCmd → o → 9`)

## Reserved Alt Keys (Non-Workspace)

These `alt-` bindings are used for navigation/modes and **must not** be
reassigned to workspaces. Forgetting this causes silent conflicts (the
workspace binding is ignored because the existing binding takes priority).

| Binding                | Purpose                   | Mode |
| ---------------------- | ------------------------- | ---- |
| `alt-h/j/k/l`         | focus left/down/up/right  | main |
| `alt-shift-h/j/k/l`   | move left/down/up/right   | main |
| `alt-f`                | fullscreen                | main |
| `alt-shift-r`          | enter resize mode         | main |
| `alt-slash`            | layout tiles toggle       | main |
| `alt-comma`            | layout accordion toggle   | main |
| `alt-tab`              | workspace-back-and-forth  | main |
| `alt-shift-tab`        | move-workspace-to-monitor | main |
| `alt-shift-semicolon`  | enter service mode        | main |
| `alt-shift-period`     | toggle sketchybar         | main |

**When adding a new workspace letter**, verify that both `alt-<letter>` and
`alt-shift-<letter>` are free. If either is reserved above, pick a different
letter — do not silently shadow the existing binding.

## Workspace ↔ Leader-Key Alignment

Aerospace workspace letters and the Hammerspoon leader-key open/quit keys
should stay in sync. When an app's workspace letter changes here, update
these in `config/hammerspoon/actions.lua`:

1. **open group** (`M.open`): the key that launches the app
2. **quit group** (`M.quit`): the key that quits the app AND the fallback
   workspace in the quit command

Also update the matching per-key icon legend in `config/bin/leader-hud`
(the `open` and `quit` group labels).

See `config/hammerspoon/CLAUDE.md` § "Leader system" for the group table.

## Development Notes

- Reload: `Alt+Shift+;` then `Esc` (service mode → reload-config)
- Nvim autocmd in `config/nvim/lua/shamindras/core/autocmds.lua` fires
  `aerospace reload-config` on `aerospace.toml` save
