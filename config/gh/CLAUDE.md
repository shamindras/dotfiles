# GitHub CLI Configuration

- **Docs**: https://cli.github.com/manual/
- **Installed version**: gh 2.87.3 (verified 2026-02-26)

## Overview

GitHub CLI with SSH protocol, custom aliases for PR/issue workflows,
and bat as pager.

## File Structure

| File         | Purpose                                |
| ------------ | -------------------------------------- |
| `config.yml` | Main config (protocol, pager, aliases) |

## Key Settings

- **Git protocol**: `ssh`
- **Browser**: blank, so gh follows `$BROWSER` (Firefox where installed, else the macOS default browser)
- **Pager**: bat
- **Telemetry**: `disabled` (gh sends usage telemetry to GitHub by default)
- **Aliases** (25+):
  - Repo: `clone` → `repo clone`, `clp` (clone to `$REPOS_DIR/`, default `~/repos`)
  - PR: `co` (checkout), `diff`, `merge`, `vpr` (view in browser)
  - Issue: `add` (create), `todo` (assigned @me), `mine`, `bugs`, `homework`
  - Utility: `zen`, `il` (issue list), `browser` (repo page)

## Cross-Tool References

- Uses **bat** for pager output
- Used by **lazygit** for PR/issue commands
- Referenced in the **Hammerspoon leader**

## Development Notes

- No reload needed; changes apply immediately
- Alias syntax validated on execution
- **git_protocol**: `https` (HTTPS first: new clones need no SSH key; git uses `gh auth git-credential`)
- **Login state**: `hosts.yml` is gh's own file in `~/.config/gh/` (a real folder; only `config.yml` is linked). It is
  not tracked; the token itself is in the macOS keychain.
