---
id: adr-24-local-hooks
type: adr
date: 2026-12-24
status: accepted
supersedes: none
---

# Layers 1 and 2 run in local git hooks, not on macOS runners

`prek.toml` runs the cheap checks where the work happens. At commit, only for the staged files: stylua, prettier,
shellcheck on the tests, the manifest check, the docs lint and zizmor. Before a push: `just test`, about 20 seconds on
the Mac. `./install` registers both hooks through the `prek` unit, with `--allow-missing-config` so a branch from before
this note still commits. `ci.yml` keeps only the Linux static job as a backstop for commits that pass through no hook
(`--no-verify`, dependabot, edits on GitHub). The two macOS jobs it ran per push are gone: over 60 runs from 2026-11-15
they waited up to 46 minutes for a runner, eight were cancelled after 15 minutes with none, and they caught nothing the
Linux job or a local run would not. [Layer 3](adr-23-bootstrap-weekly.md) is unchanged; see
[testing](adr-12-testing.md).
