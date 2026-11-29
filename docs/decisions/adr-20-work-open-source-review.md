---
id: adr-20-work-open-source-review
type: adr
date: 2026-11-29
status: accepted
supersedes: none
---

# Work packages pass Xero's open source checks

Every package the work profile installs passes Xero IT's three checks: a permissive licence or one fine for local
use, a security sense-check (reputable, maintained, telemetry noted), and no internal data sent to third parties. The
2026-11-18 review kept WezTerm and ripgrep-all, and turned off Raycast (closed source, AI and cloud sync), Spotify
(closed source) and the SF Pro font (Apple's licence) for work. p7zip became `sevenzip`, the official 7-Zip, in both
profiles. A new work package gets the same three checks before it is turned on.

Without Raycast, the Hammerspoon leader's search keys use Spotlight (`s f` files, `s c` clipboard) and the Raycast-only
keys are unbound.

`setup-macos` leaves three things alone at work, each a profile setting: disk image verification stays on, the login
window (host info and lock screen message) is the employer's to set, and AirDrop is not widened to every interface.

Telemetry the review noted is off in both profiles: Homebrew analytics from the first `brew` call (`bootstrap`,
`install`), gh usage telemetry (`config/gh/config.yml`), Hammerspoon crash upload (`init.lua`) and VS Code telemetry
(`settings.json`).

The audit before the first work run (2026-11-29) trimmed further: Rust, newsboat (with its `feed` session) and VS Code
are off at work, `setup-macos` skips its two remaining root-level tweaks there (`system_wide_tweaks`), HTTPie's update
check is off, and leader keys for apps a profile lacks (NordVPN pause, YouTube in Firefox) are unbound.

GitHub at work is Xero's GitHub Enterprise, set up by hand: the `ssh` and `gh-dash` units are off there (no Homebrew
OpenSSH, nothing linked into `~/.ssh`, no extension installs), and `setup-github-auth` is a home-only script.
