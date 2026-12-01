---
id: adr-21-surfingkeys-per-profile
type: adr
date: 2026-12-01
status: accepted
supersedes: none
---

# Surfingkeys config is rendered per profile

`config/surfingkeys/surfingkeys-config.js` stays the one hand-edited file. `manifest_render` writes a copy for each
profile to `generated/<profile>/surfingkeys-config.js`, and that copy is what gets pasted into the extension's settings
on each Mac (Firefox at home, Chrome at work). The personal search engines (libgen, Anna's Archive, softarchive, and
their `Ctrl-l`, `Ctrl-n`, `Ctrl-s` keys) sit between marker comments and are kept only where the profile sets
`personal_search_engines`: on at home, off at work. The `surfingkeys` unit is managed at work so its copy is rendered;
it installs nothing (the extension is MIT-licensed and added in the browser by hand). Follows
[values, not branches](pattern-values-not-branches.md) and [Xero's open source checks](adr-20-work-open-source-review.md).
