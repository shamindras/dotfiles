---
id: adr-22-ci-skips-upstream-breaks
type: adr
date: 2026-12-04
status: accepted
supersedes: none
---

# CI leaves out a package that upstream has broken

When a package fails in the real bootstrap for a reason outside this repo (for example a cask whose vendor re-uploaded
the download, so Homebrew's checksum is stale), CI sets `DOTFILES_SKIP_PACKAGES` on the bootstrap step instead of
changing the manifest or pinning a version. `./install` leaves those packages out of that run and lists each one as
skipped in its summary, so nothing is skipped silently. The comment next to the variable in `.github/workflows/ci.yml`
names the upstream fix and a date to revisit; once the fix lands, the entry is removed. `manifest.json` and
`generated/` stay as they are, so a real Mac still installs the package. First used for `libreoffice` 26.8.3
(Homebrew/homebrew-cask#307871).
