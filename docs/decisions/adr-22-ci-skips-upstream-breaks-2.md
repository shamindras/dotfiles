---
id: adr-22-ci-skips-upstream-breaks-2
type: adr
date: 2026-12-17
status: accepted
supersedes: adr-22-ci-skips-upstream-breaks
---

# CI leaves out a package that upstream has broken

When a package fails in the real bootstrap for a reason outside this repo (for example a cask whose vendor re-uploaded
the download, so Homebrew's checksum is stale), CI sets `DOTFILES_SKIP_PACKAGES` on the bootstrap step instead of
changing the manifest or pinning a version. `./install` leaves those packages out of that run and lists each one as
skipped in its summary, so nothing is skipped silently. The variable and the comment next to it, which names the
upstream fix and a date to revisit, live in `.github/workflows/bootstrap.yml`, where the bootstrap now
[runs weekly](adr-23-bootstrap-weekly.md); once the fix lands, the entry is removed. `manifest.json` and `generated/`
stay as they are, so a real Mac still installs the package. Replaces
[the earlier note](adr-22-ci-skips-upstream-breaks.md), which placed the variable in `ci.yml`.
