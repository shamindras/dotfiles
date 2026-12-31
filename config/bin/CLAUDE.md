# Custom Scripts (bin)

- **Docs**: N/A (custom scripts)
- **Installed version**: N/A

## File Structure

| File                  | Purpose                                                                |
| --------------------- | ---------------------------------------------------------------------- |
| `book-librarian`      | Library pipeline CLI (rename to `author-year-title`, DjVu→PDF conversion, books.bib generation, manifest-driven incremental sweeps); thin launcher over `config/booklib/` — see `config/booklib/CLAUDE.md` |
| `brew-update`         | Canonical Homebrew pipeline for this profile's `generated/<profile>/Brewfile` (Caskroom sweep → mode detect {steady/drift/bootstrap} → manifest drift report (read-only: installed but not in the manifest, in the manifest but not installed, provided outside Homebrew) → update → upgrade --greedy (tolerant) → bundle install of what is declared and present (bootstrap mode: everything) → cleanup → restart AeroSpace when its server is older than the installed CLI, and espanso when its cask was upgraded → summary). Never writes the Brewfile or manifest and never installs something new in drift mode (`./install` or `brew install` does); dispatches to a WezTerm popup when invoked without a TTY (and waits there for the window size to settle before printing, so the first lines are not reflowed); prints its start time on the first and last line, so a popup left open from an earlier run is recognisable |
| `btm-popup`           | Opens bottom (btm) monitor in popup terminal                           |
| `close-notifications` | Dismisses all macOS Notification Center alerts (grouped and individual) |
| `empty-trash`         | Empty Finder trash and switch to aerospace workspace B                 |
| `fastopen`            | Launch a macOS app by path (`fastopen <app-path> [--fullscreen W --return W]`, POSIX sh). `--return` opens in the background (`open -g`), so the app never flashes up before the switch (NordVPN, OpenSuperWhisper). Paths come from the app registry (`manifest.json` app blocks) via Hammerspoon's `apps.lua`; Finder's AppleScript `reopen` is its unit's `open_command` |
| `gc`                  | Git-related utility script                                             |
| `ipad-mirror`         | Open QuickTime straight into a movie-recording window (bypasses the launch file picker, where Cancel quits the app); live view of a USB-connected iPad for Zoom screen sharing, routed to aerospace workspace 9 with focus following; leader `RCmd → o → 9` opens, `RCmd → q → 9` quits to workspace B (W when B has no window); `ipad-mirror` zsh alias |
| `leader-hud`          | Update sketchybar leader key HUD (show/hide with group labels)         |
| `move-books`          | Wipe `.DS_Store` FIRST (`wipe-ds-store`, same sweep as leader `RCmd → r → w`), rename epubs in Downloads (`rename-ebooks`, rename precedes move by user preference), then sweep Downloads → books library (pdf/djvu → reference_books, epub → ebooks, misfiled ref epubs → ebooks), then detach a silent `book-librarian sweep --async --apply` (converts/renames new arrivals, updates manifest + books.bib; no notification — check `book-librarian status`); leader `RCmd → r → m` + `mvb` alias; dirs env-overridable (`MOVE_BOOKS_{DOWNLOADS,REF,EBOOKS}`) for testing |
| `rename-ebooks`       | Normalize epub filenames to `author-year-title.epub` (`[a-z0-9-]`, edition year, ≤6 title words) from embedded OPF metadata; python3 stdlib only, slug rules + OPF parsing imported from `config/booklib/` (single source of truth); skips + reports files with unusable metadata or collisions; appends undo pairs to `$XDG_STATE_HOME/rename-ebooks/rename-log.tsv`; `--dry-run` + optional dir arg; pdfs ignored by design |
| `nordvpn-pause`       | `on\|off\|toggle\|status` — pause NordVPN for 15 min / secure (resume a pause, or quick-connect when disconnected) without a CLI: `hs -c` into `config/hammerspoon/nordvpn.lua`, which presses the connection card's AX-identified buttons (no focus change); re-creates the window with `open -g` if it was closed; TTY → stdout, else sketchybar leader label (⏸ / ▶ / ✗, 2s linger); leader `RCmd → r → n` (toggle) + `nordvpn-pause` zsh alias |
| `quit-app`            | Switch workspace first, then lazy-quit app in background with notify   |
| `run-as-user`         | Execute a command as the console user (root→user context switch)       |
| `scratch-new`         | Create (or reuse) a markdown scratch note in `$NOTES_DIR/scratch` and print its path; `--open` prompts for a title when none given and execs nvim on line 3 in insert mode; `--last` prints the newest. Shell twin of nvim `util/scratch.lua` (slug rule in `config/zsh/CLAUDE.md`); called by zsh `ns`, tmux `prefix O s` / `CMD+S`, and `sesh` `scratch.sh` |
| `site-post`           | Run a shamindras.com post recipe (`new`, `open`, `preview`, `posts`, `prose`) in `$REPOS_DIR/ss_personal_website` (`--root <dir>` for a post worktree, `--repo` prints the path); single source of truth for where the site lives, called by zsh `es`, nvim `util/essays.lua` (`<leader>e*`) and the television `site-posts` / `site-new` channels |
| `sesh-dir-picker`     | fzf picker for ad-hoc sesh sessions from `config/sesh/dirs.list`       |
| `wipe-ds-store`       | Remove `.DS_Store`: recursive in books library + Downloads + Documents, depth-1 in `$HOME`; single source of truth for leader `RCmd → r → w` and the `move-books` preamble |
| `yazi-tabs`           | Launch yazi with curated preloaded tabs (Documents, Downloads + books library incl. ebooks); single source of truth for tab data + name/index resolution, called by zsh `yt`, tmux `prefix O y`, and sesh scripts; feeds `YAZI_STARTUP_TABS`/`YAZI_ACTIVE_TAB` to `config/yazi/init.lua` |

## quit-app

**Default flow** (workspace-first): resolve target workspace → switch
workspace instantly → show pending `… <app> quitting` label (lavender,
instant feedback) → background { settle delay → quit app → poll exit →
sketchybar notification (green ✓ success / red ✗ failure, 2s linger) }.

The settle delay between workspace switch and quit signal is per-app
(`SETTLE_DELAY` lookup): 1.0s default, 1.5s for non-native apps whose
shutdown steals focus (DjView, JDownloader2), 0.3s for menu-bar-centric
apps whose quit never touches window focus (NordVPN). The ✓ label only
appears once the exit is verified, so the pending label covers the
settle + app-teardown gap that was previously silent.

**`--activate-quit` flow**: quit first (activate app, then Cmd+Q) →
poll exit → animation delay → switch workspace. No background, no
notification. Escape hatch for apps that ignore the quit Apple Event —
no current callers (Finder was thought to need it, but it responds to
the plain quit event, so it now uses the default workspace-first flow).

If the app isn't running, workspace-first mode switches workspace and
exits immediately (idempotent, no notification).

**Process detection**: "running" is `pgrep -xi <app-name>` by default, so
an app whose executable is not named after the app needs an override in the
`case "$APP_NAME"` block (DjView → `djview`, JDownloader2 → `-f
JDownloader2.app`, WezTerm → `wezterm-gui`, Claude → the anchored bundle
path). Without one the script sees "not running", switches workspace and
never sends the quit.

**Several instances** (Claude Desktop opened again with `open -n`): the
quit Apple Event is addressed by app name and ends exactly one process, so
`_quit_all` sends one per round, waits for the matching-process count to
drop, and repeats (5 rounds max). A round with no progress falls back to
`pkill -TERM` on the remaining matches (Electron quits gracefully on it)
and one last poll. Single-instance apps take one round, unchanged. To quit
only one Claude instance use leader `RCmd → c → q` (`claude.lua`), not this
script.

**`--save-check <home-workspace>`** (TextEdit): before switching away,
query the app for documents with unsaved changes
(`count of (documents whose modified is true)` via osascript). If any are
dirty — or the query errors (fail safe) — switch to `<home-workspace>`,
activate the app, and fire the quit there, which presents the native save
dialog on-screen instead of on the destination workspace. A background
watcher then waits (user-paced, ~120s cap) for the dialog to resolve: if
the app exits (Save / Don't Save) it switches to the destination workspace
and posts the green quit notification; if it stays running (Cancel) it
leaves you on `<home-workspace>` with a yellow `⚠ <app> unsaved` notice.
Only an exact count of `0` is treated as clean and proceeds with the normal
workspace-first quit.

### Flags

| Flag                       | Description                                           |
| -------------------------- | ----------------------------------------------------- |
| `--pkill <process>`        | Kill via `pkill -x` instead of osascript              |
| `--pkill-f <pattern>`      | Kill via `pkill -f` for pattern-based matching        |
| `--activate-quit`          | Activate app then send Cmd+Q (quit-first, no bg)      |
| `--delay <seconds>`        | Override POST_EXIT_DELAY (default 0.3, use 0 to skip) |
| `--check <process>`        | If process is running (`pgrep -xi`), use primary ws   |
| `--check-occupied`         | If primary workspace has a window, use it             |
| `--fallback <workspace>`   | Otherwise switch here (needs one of the two checks)   |
| `--save-check <workspace>` | Unsaved docs: quit on its workspace (save dialog)     |

## Development Notes

- Symlinked to `~/.config/bin` during install (`${XDG_CONFIG_HOME}/bin` in
  `manifest.json` setup steps) — NOT on `PATH`; callers use absolute paths
- Scripts must have executable permissions (`chmod +x`)
- `fastopen` uses POSIX sh (not zsh) for minimal overhead
- `nordvpn-pause` needs Hammerspoon running with `hs.ipc` loaded (it is the
  AX bridge); without it the script fails fast with `✗ Hammerspoon unreachable`
