---
id: adr-25-work-bare-essentials
type: adr
date: 2026-12-29
status: accepted
supersedes: none
---

# The work Mac installs only what a config or a daily habit uses

Before the first work bootstrap each package was traced through the configs, the scripts and Homebrew's dependency
graph, and the ones nothing depends on were turned off for work: broot, btop (bottom stays, and the `top` alias falls
back to it), commitizen, pandoc and television, plus the yazi previewers for formats that do not turn up at work
(djvulibre, ffmpeg, imagemagick). duf and direnv left both profiles: nothing referenced duf, and direnv had no shell
hook, so it did nothing. poppler, unar and rsync stay at work. yazi's `requires` now lists only what its own keys and
PDF preview need; the other previewers come from the personal and docs modules, so a profile without them only loses
those previews. Apps no longer check for their own updates (WezTerm, Ghostty, lazygit), because Homebrew upgrades them,
and the shell exports `DO_NOT_TRACK=1`. This builds on the [open source review](adr-20-work-open-source-review.md) and
the [day-one modules](adr-05-work-modules.md).
