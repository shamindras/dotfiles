---
id: adr-26-work-wezterm-fonts
type: adr
date: 2026-12-30
status: accepted
supersedes: none
---

# The work Mac installs every open-source font WezTerm can switch to

WezTerm's `font_library` (`config/wezterm/utils/appearance.lua`) lists fonts to switch between, but their casks sit in
`fonts-extra`, which the work profile leaves out, so a switch at work silently showed JetBrains Mono. The active font
(Victor Mono) now lives in the `terminal` module, required by wezterm and ghostty, and the work profile turns on each
other library font one by one rather than the whole module, so the three fonts no config names (Fira Code, Hasklug,
UDEV Gothic) stay home-only. Every font turned on is OFL, MIT or Apache licensed (checked in each font's own repository
on 2026-12-30), has no telemetry and sends nothing anywhere, so it passes the
[open source review](adr-20-work-open-source-review.md). Input stays home-only: its own licence covers programming on
"your own computer" and is not open source, which a company-owned Mac may not meet. This refines the
[bare-essentials rule](adr-25-work-bare-essentials.md): a font a config can select counts as used.
