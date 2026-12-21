# sesh Configuration

## Overview
sesh (by Josh Medeski) is a tmux session manager that discovers sessions from
active tmux sessions, zoxide records, and `sesh.toml` config. It is the
**single source of truth** for session persistence: layouts are declared in
`sesh.toml` + startup scripts, so any session can be recreated from scratch.
tmux-resurrect/continuum were removed 2026-07 — snapshot restores were never
exercised (auto-restore off, real programs not whitelisted) and the plugins
only added stale-state failure modes.

Docs: https://github.com/joshmedeski/sesh
Installed version: sesh 2.34.0 (verified 2026-10-29)

## Persistence Model

The tmux **server** is a daemon independent of WezTerm: quitting the
terminal app kills only the tmux *client* (the viewer), never the sessions
or the processes inside them. Attaching to any one session reaches the
whole server — every other session is one picker away.

| Layer | Owns | Survives |
|-------|------|----------|
| tmux server | Live sessions + running processes | WezTerm quits, client detaches |
| sesh (`sesh.toml` + scripts) | Declarative layouts for (re)creation | Everything, incl. reboots |

Startup scripts only run when sesh creates a **new** session. On reconnect
to a live session, sesh just attaches/switches — no re-run.

The first `[[session]]` in `sesh.toml` is where `sra` lands and the top row
of the picker — `notes` is kept there on purpose.

**Session tiers:**

| Tier    | Source                              | Layout                        | Reboot recovery              |
|---------|-------------------------------------|-------------------------------|------------------------------|
| sra     | `sesh.toml` `[[session]]`           | per-session script            | `sra`                        |
| ad-hoc  | `dirs.list` (exact paths + globs)   | `default.sh` via `[default_session]` | re-pick (`Cmd-Ctrl-K` / `sn`) |
| promote | `/sesh-promote` skill (ad-hoc → sra)| custom generated script       | joins `sra` automatically    |

**Recovery for a broken session:** `sesh-reset <name|alias>` (zsh function):
1. Kills the tmux session(s)
2. Creates detached tmux sessions + runs startup scripts (bypasses `sesh connect`
   to avoid blocking on attach)
3. Attaches/switches to the first session

## File Structure

| File | Purpose |
|------|---------|
| `sesh.toml` | Template: session definitions (name/path/script/alias/icon), picker `[tui]`/`[icons]`/`sort_order`, `[[wildcard]]` tree icons, `[default_session]` fallback layout. Paths use `$REPOS_DIR` / `$NOTES_DIR` (sesh expands env vars). `manifest_render` writes `generated/<profile>/sesh.toml` with only the profile's `sesh_sessions` (home: all 7; work: dots, notes, scratch) plus `import = ["~/.config/dotfiles/sesh.local.toml"]`, an untracked per-machine file install creates empty (work project sessions go there, never in git). Install links `~/.config/sesh/{sesh.toml,scripts,dirs.list}` file by file |
| `dirs.list` | Ad-hoc launchable directories (read by `sesh-dir-picker`) |
| `scripts/helpers.sh` | Shared helper functions (sourceable library, not executable) |
| `scripts/default.sh` | Generic ad-hoc layout (`[default_session]` startup) |
| `scripts/*.sh` | Per-session startup scripts (window layouts) |
| `scripts/journal-layout.lua` | nvim script run by `notes.sh` for the journal window split (sesh-only; nothing in `config/nvim` references it) |
| `CLAUDE.md` | This documentation file |

## Helper Library (`scripts/helpers.sh`)

Sourceable library providing DRY window-creation functions. Most functions
take `session` and `work_dir` as positional args. Exception:
`sesh_focus_window` takes `session` and `window_name`.

| Function                 | What it does                                                                       |
|--------------------------|------------------------------------------------------------------------------------|
| `sesh_window_items`      | Rename window 1 to "items", run `taskwarrior-tui;clear`                            |
| `sesh_window_claude`     | Rename window 1 to "claude", clear screen + run `claude` (inherits cwd)            |
| `sesh_window_claude_new` | New window, clear + run claude (use when another window owns W1). Optional `$3` window name (default `claude`), `$4` claude command (default `claude`) |
| `sesh_window_nvim`       | New window "nvim", launch nvim with Snacks file picker                             |
| `sesh_window_term`       | New window "term", plain shell                                                     |
| `sesh_window_yazi_tabs`  | New window "yazi" w/ preloaded tabs — persistent: runs `yt -W` in the shell        |
| `sesh_focus_window`      | Select/focus a named window                                                        |

Yazi tab data (names, paths, profiles) lives in `~/.config/bin/yazi-tabs`
(`config/bin/yazi-tabs`), the single launcher shared with the zsh `yt`
function and tmux `prefix O y`. `sesh_window_yazi_tabs SESSION WORK_DIR
[yt args...]` creates a plain shell window and `send-keys`s `yt -W` into
it (same persistent pattern as nvim/items/newsboat — quitting yazi drops
to the prompt, the window survives). Extra args forward verbatim: most
sessions pass `downloads` (active tab); `feed.sh` passes
`--profile books`.

Yazi starts lazily in these windows: `yt` waits until its pane is the
focused pane of the displayed window before launching, so a fresh session
shows a waiting shell in the yazi window until you first visit it. Reason:
image-preview detection only works from the visible pane (see
`config/yazi/CLAUDE.md` § Image previews inside tmux).

Per-session scripts source helpers via:
```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"
```

## Startup Script Conventions

All scripts use:
- `#!/usr/bin/env bash` shebang
- `set -Eeuo pipefail` strict mode
- `SESSION` var matching the session name in `sesh.toml`
- `WORK_DIR` from `${REPOS_DIR:-$HOME/repos}` (repos) or `${NOTES_DIR:-$HOME/notes}` (notes, scratch)
- `sesh_window_claude` renames window 1, all other windows use `tmux new-window` or inline rename

### Window Layout by Session

| Session  | W1       | W2      | W3           | W4             | W5     | W6     | Focus    |
|----------|----------|---------|--------------|----------------|--------|--------|----------|
| (ad-hoc) | claude   | yazi    | nvim         | term           | —      | —      | claude   |
| dots     | claude   | yazi    | nvim         | term           | —      | —      | claude   |
| play     | claude   | yazi    | nvim         | term (uv venv) | —      | —      | claude   |
| career   | claude   | yazi    | nvim         | term           | —      | —      | nvim     |
| blog     | claude   | yazi    | nvim         | preview        | term   | —      | nvim     |
| notes    | journal  | yazi    | cl-dl-recent | cl-zk-notes    | ideas  | term   | journal  |
| feed     | newsboat | yazi    | term         | —              | —      | —      | newsboat |
| scratch  | nvim     | yazi    | term         | —              | —      | —      | nvim     |

The `notes` session runs two claude windows: `cl-dl-recent` opens in
`~/Downloads` with `claude --continue || claude` (resumes the most recent
Downloads session — e.g. booklib/bibtex work — falling back to a fresh
session when there is no history to continue), and `cl-zk-notes` runs a
plain `claude` in the zk notes dir.

Every `yazi` window opens with these tabs (left → right):
WORK_DIR · Documents · Downloads (active) · books/reference_books · 00_now_reading · 01_next_up · 02_on_deck · 03_backlog · books/ebooks.
The `feed` session uses the `books` profile (no Documents/Downloads tabs —
its WORK_DIR already is Downloads) so its yazi has 7 tabs instead of 9.

### Common Window Patterns

| Window     | Setup |
|------------|-------|
| `items`    | `sesh_window_items` — renames window 1, runs `taskwarrior-tui;clear`                   |
| `claude`   | `sesh_window_claude` (renames W1) or `sesh_window_claude_new` (new window; optional window name + command — `notes` uses it for `cl-dl-recent` / `cl-zk-notes`) |
| `nvim`     | `sesh_window_nvim` — nvim with Snacks file picker (`scratch` session: inline, opens the scratch picker `require("shamindras.util.scratch").pick()` instead) |
| `term`     | `sesh_window_term` — plain terminal                                                     |
| `yazi`     | `sesh_window_yazi_tabs` — persistent shell window running `yt -W` (preloaded tabs)       |
| `preview`  | `just preview` (`blog` session only, inline) — the site's live preview, drafts shown, no browser opened; click the printed `localhost:8080` URL; `just preview <short>` for one post's worktree |
| `journal`  | Explicit cd + rsync + `zk new --print-path` + `nvim +'luafile journal-layout.lua'` (`notes` session only, inline — avoids alias race) |
| `newsboat` | `newsboat` (`feed` session only, inline)                                                 |

### Journal window layout (`notes` session)

`notes.sh` resolves today's note with `zk new --no-input --print-path journal`
(creates it if missing, prints the existing path otherwise, never launches
an editor) and opens it with `nvim +'luafile ~/.config/sesh/scripts/journal-layout.lua'`.
The script reproduces the hand sequence `<leader>wz`, `5<leader>wj`, `zv`:

- Bottom window (8 rows): the first H2 titled "tasks" (any case, falls back
  to the first H2) floated to the top via the buffer-local `zv`, cursor on
  the first task.
- Top window: the next H2 after it (falls back to the last H2), same
  treatment, cursor on the first entry. Focus ends here.
- Runs from the first `CursorHold` (idle main loop, after the ftplugin's
  auto-collapse). A timer would fire inside lazy.nvim's startup `vim.wait`,
  where a set viewport is re-derived at the next redraw.
- `sesh-reset` creates sessions detached at the terminal's full height; the
  attach-time resize (tmux status line) recentres the non-current window, so
  a `VimResized` within 3 s re-applies the placement once.

`zv` is invoked through `:normal` (no bang) so it is the mapping from
`config/nvim/ftplugin/markdown_folds.lua`; the nvim config is not modified.

The same layout is available from any shell via the zsh function `kd`
(`kds` syncs templates first) — `config/zsh/functions/kd` runs the same
`zk new --print-path` + `nvim +luafile` pair, so keep the two in step.

## Picker (sesh's built-in TUI)

The picker is sesh's own (`sesh picker`, configured under `[tui]` and
`[icons]` in `sesh.toml`), not fzf. Rows: live tmux sessions first (most
recently attached on top, the attached one hidden by `-H`), then
`[[session]]` entries in file order, then zoxide; `-d` hides duplicate
names. A faint rule separates the groups. The attached session therefore
shows only as its config row, alone below the rule — that position is the
"you are here" marker (sesh cannot annotate config rows). The preview
pane is off; `ctrl+o` shows it for one run (live sessions: active pane
capture, otherwise a directory listing).

| WezTerm       | tmux         | Command                              | Use                                |
| ------------- | ------------ | ------------------------------------ | ---------------------------------- |
| `CMD+K`       | `prefix N s` | `sesh picker -Hd`                    | primary: alias, `#` + digit, fuzzy |
| `CMD+Shift+K` | `prefix N #` | `sesh picker -Hd -q '#'`             | same picker, rows pre-numbered     |
| `CMD+J`       | `prefix N j` | `switch-client -l`, else `sesh last` | toggle to the previous session     |
| `CMD+Ctrl+K`  | `prefix N d` | `~/.config/bin/sesh-dir-picker`      | ad-hoc session from `dirs.list`    |

Inside the picker:

| Keys            | Effect                                                              |
| --------------- | ------------------------------------------------------------------- |
| `dd` (an alias) | connects the moment the alias is complete (no Enter), 150 ms grace  |
| `/`             | browse aliased sessions only; completing one connects               |
| `#` then `1-9`  | jump by row; row 1 is always what `CMD+J` would reach               |
| any other text  | fuzzy filter, Enter connects                                        |
| `ctrl+x`        | kill a tmux row / prune a zoxide row (confirmation; was `ctrl-d`)   |
| `ctrl+o`        | toggle the preview pane (off by default; needs ≥100 columns)        |

`#` numbers are a **recency stack**, not a fixed index: every switch
reshuffles the live group. Aliases are the fixed targets.

### Aliases and icons

| Session | Alias | Icon | Session | Alias | Icon |
| ------- | ----- | ---- | ------- | ----- | ---- |
| notes   | `nn`  | 📓   | career  | `cc`  | 💼   |
| play    | `pp`  | 🧪   | blog    | `bb`  | ✍️   |
| dots    | `dd`  | 🔧   | feed    | `ff`  | 📰   |
| scratch | `ss`  | 📝   |         |       |      |

First letter doubled, `alias_auto_connect = true` on all seven. Aliases must
be unique case-insensitively (sesh errors otherwise) and never a single
letter — auto-connect would fire on the first keystroke of any fuzzy search.
Aliases also work on the CLI: `sesh connect dd`, `sc dd`, `sesh-reset dd`.
The `blog` icon carries a trailing space because variation-selector emoji
(`✍️`) measure two cells but WezTerm draws one.

Ad-hoc directories get a tree icon from `[[wildcard]]` blocks mirroring the
`dirs.list` roots (📦 repos, 📚 resources, 🎧 entertainment). Each root is
listed twice — `~/Dropbox/...` and `~/Library/CloudStorage/Dropbox/...` —
because sesh reports whichever spelling zoxide recorded. Wildcards carry
**icons only**; a wildcard `startup_command` would override `default.sh`.

`strict_mode = true` rejects unknown fields, and the `#:schema` directive
on line 1 gives taplo (already in the nvim LSP/conform setup) completion
and diagnostics. Validate with `sesh list -c --json | jq .`.

Rollback to the old fzf popups: revert the single commit
`feat(tmux): replace fzf session pickers with sesh picker`; aliases,
validation and `sesh last` are independent of it.

## Workflow Guide (tldr)

Four scenarios, four commands. Mental model: you attach to the tmux
*server*, not a session — landing anywhere makes every session reachable.

| Situation                          | Command             | Effect                                          |
| ---------------------------------- | ------------------- | ----------------------------------------------- |
| Quit WezTerm, back to work         | `sc` (or `ta` = `tmux attach`) | Reattach — everything intact, nothing re-run |
| Work in a non-sra directory        | `Cmd-Ctrl-K` / `sn` | Pick from dirs.list → session w/ default layout |
| After a reboot, stand up all       | `sra`               | Recreate all sesh.toml sessions fresh           |
| One session is broken              | `sesh-reset <name>` | Kill + recreate just that session               |

### Closed WezTerm but tmux is still running (the common case)

The server and all processes are still alive. Reopen WezTerm and run:
```
sc                          # fzf-pick a session, attach (nothing killed)
ta                          # or: name-free `tmux attach`, lands in most-recent session
```
Do NOT run `sra` here — it kills the live sessions and rebuilds defaults.

`sc` is a zsh autoloaded function (`config/zsh/functions/sc`): bare `sc`
fzf-picks a session, `sc <name|alias>` connects directly — attaches if
the session is alive, creates it from sesh.toml if not. Note `sesh connect`
requires a session name or alias — there is no built-in name-free mode.

### Computer restart / cold start

A reboot kills the tmux server and every process in it — running programs
are not recoverable, by any tool. Recreate fresh:

```
sesh-reset --all            # alias sra: every sesh.toml session (derived
                            # via `sesh list -c`; lands in the first entry)
```

Or connect one at a time: `sc`, `sesh connect notes`, or the picker.

### Reset a broken session

```
sesh-reset notes            # kill + recreate from sesh.toml
sesh-reset notes feed       # multiple sessions
```

### Day-to-day

- Switch sessions: `CMD+K` then an alias (`dd`), or `CMD+J` to toggle
- Connect to config session: `sesh connect <name|alias>` or `sc <name|alias>`

## Ad-hoc Sessions (dirs.list + default layout)

`~/.config/bin/sesh-dir-picker` (bound to `Cmd-Ctrl-K` / `prefix N d`;
zsh function `sn` from a bare shell) fzf-picks a directory from
`dirs.list` and `sesh connect`s it. Because the directory has no
`[[session]]` entry, sesh applies `[default_session].startup_command` →
`scripts/default.sh` (self-derives session/path; per-session
startup_commands always win).

`dirs.list` format — env-var literals (`${REPOS_DIR}`, `${DROPBOX_DIR}`, `${HOME}`)
expanded at read time, `#` comments:

| Pattern     | Meaning                                              |
|-------------|------------------------------------------------------|
| `<path>`    | exact entry (auto-appended on first launch)          |
| `<path>/*`  | every child dir launchable (`/*/*` for grandchildren) |
| `<path>/**` | recursive fd scan (depth ≤4, hidden/.git excluded)   |

Behaviors to know:

- Paths owned by `[[session]]` entries are auto-excluded from the picker.
- Picking an untracked dir appends it to dirs.list (graduation) —
  append-only, `${DROPBOX_DIR}`-normalized, deduped.
- `[default_session]` also furnishes plain `sesh connect <dir>` and the
  old picker's `ctrl-x` zoxide connects — intended consistency. Opt a
  session out with `disable_startup_command = true` in its `[[session]]`.
- Ad-hoc sessions survive WezTerm quits (tmux server owns them) but die
  on reboot and are NOT part of `sra` — recovery is one re-pick.

## Adding a New Session

Run `/sesh-promote <dir>` to graduate an ad-hoc directory interactively
(generates the block, script, and doc updates). Manual steps:

1. Add a `[[session]]` block to `sesh.toml` with name, path,
   startup_command, a unique two-letter alias (+ `alias_auto_connect`)
   and an icon — after the other `[[session]]` blocks and **before** the
   `[[wildcard]]` and `[default_session]` tables
2. Create matching script in `scripts/` — source `helpers.sh` and use shared
   functions for standard windows (nvim, claude, term, yazi)
3. Add session-specific windows inline after the shared calls
4. `chmod +x` the new script
5. Run `sesh connect <name>` to test

Promoted/added sessions join `sesh-reset --all` automatically (derived
from `sesh list -c`).
