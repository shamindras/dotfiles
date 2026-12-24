---
id: adr-15-keeping-fresh-2
type: adr
date: 2026-12-24
status: accepted
supersedes: adr-15-keeping-fresh
---

# Pins move by hand; no weekly update job

`just update-all` moves the pins (nvim plugins, zsh plugin pins, yazi, treesitter, submodules) from the Mac, and
`just outdated` shows what is behind. The weekly GitHub job is removed: all six scheduled runs from 2026-11-16 to
2026-12-21 failed, because the repository does not let GitHub Actions open pull requests, and each one still held a
macOS runner. The mise scoreboard went with it and never recorded a row. Dependabot still moves the action pins.
Replaces [the earlier note](adr-15-keeping-fresh.md).
