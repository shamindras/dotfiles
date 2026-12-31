# Hammerspoon Configuration

- **Docs**: <https://www.hammerspoon.org/docs/>
- **GitHub**: <https://github.com/Hammerspoon/hammerspoon>
- **Installed version**: Hammerspoon 1.1.1 (verified via `brew info hammerspoon`)

## Overview

Userspace keyboard remapper + modal leader system covering tap-hold
remaps, the right-cmd leader sequence, and Caps→F18 at the HID layer.

Hammerspoon requires only an Accessibility grant — no root, no
kernel extension, no DriverKit. The most defensive escape hatch
on a fully-frozen keyboard is SSH-from-phone (home profile, where Remote
Login is on), then `pkill -x Hammerspoon`.

## File Structure

```text
config/hammerspoon/
├── CLAUDE.md
├── init.lua                                # entry; requires leader + taphold
├── leader.lua                              # hs.hotkey.modal scaffold + idle timer
├── taphold.lua                             # 4 tap-hold remaps via hs.eventtap
├── hud.lua                                 # SketchyBar leader HUD bridge
├── actions.lua                             # ~60-action data table (7 groups)
├── apps.lua                                # open/quit groups + HUD labels from resolved.json
├── nordvpn.lua                             # NordVPN pause/resume/connect via AX ids
├── claude.lua                              # Claude Desktop deep links, AX focus, instances
└── launchagents/
    └── com.local.hidutil-remap.plist       # Caps→F18 + F1..F12→media at login
```

## Crash data

`init.lua` calls `hs.uploadCrashData(false)`, so crash reports (which carry file
paths and extension names) stay on the Mac and are not sent to the project's
Sentry.

## XDG location

Hammerspoon defaults to `~/.hammerspoon/`. The project is symlinked
to `$XDG_CONFIG_HOME/hammerspoon/` (the entire directory) by
`manifest.json` (rendered into `generated/<profile>/dotbot.json`). The actual config path is overridden via:

```sh
defaults write org.hammerspoon.Hammerspoon MJConfigFile \
  "$XDG_CONFIG_HOME/hammerspoon/init.lua"
```

This is set by `scripts/setup/setup-hammerspoon` and is the only
mechanism (Hammerspoon discussion [#3730](https://github.com/Hammerspoon/hammerspoon/discussions/3730)).
The `defaults write` must happen BEFORE Hammerspoon first reads its
config; the setup script enforces ordering.

## Tap-hold remaps (taphold.lua)

| Physical key  | Tap (<200ms, no chord)  | Hold                                    |
| ------------- | ----------------------- | --------------------------------------- |
| Caps Lock     | Escape                  | Left Control (synth'd via flag event)   |
| Left Control  | Escape                  | Left Control (natural)                  |
| Right Command | Enter leader modal      | Right Command (natural)                 |
| Right Option  | Right Option (natural)  | nav layer (ROpt+Bspc → ForwardDelete)   |

Implementation notes:

- **Caps Lock** is invisible to `hs.eventtap` at the firmware level.
  The companion LaunchAgent (`com.local.hidutil-remap.plist`) remaps
  it to **F18** via `hidutil`; `taphold.lua` intercepts F18 instead.
- For F18 we synthesize a `ctrl` flag-change event on key-down/up so
  chord-style usage (F18 + letter) still presents as LCtrl + letter
  to downstream apps.
- The three real modifiers (LCtrl, RCmd, ROpt) propagate naturally
  during the hold; only the tap action is synthesized.
- `hs.eventtap.checkKeyboardModifiers(true)` is used to distinguish
  L/R sides — `event:getFlags()` collapses both into a single bit.
- A `hs.usb.watcher` re-kickstarts the LaunchAgent on every USB
  attach/detach to mitigate documented hidutil drift on long uptime
  (amarsyla/hidutil-key-remapping-generator [#3](https://github.com/amarsyla/hidutil-key-remapping-generator/issues/3)).

## App registry (apps.lua)

The open (`o`) and quit (`q`) groups are not hand-written. `apps.lua`
reads `~/.config/dotfiles/resolved.json` (install links it to
`generated/<profile>/resolved.json`) and builds one open and one quit leaf
per entry in its `leaders` map, plus the HUD label for each group. A
profile only gets leaves for the apps it has, and leader key `b` follows
the browser role (Firefox at home, Chrome at work). Only the two key-9
leaves (`ipad-mirror`, quit QuickTime) stay in `actions.lua` as extras.

`M.build` is pure Lua (tested headless by `scripts/test/check-hammerspoon`
against both profiles and against the old hand-written tables); `M.load`
reads the file and, if it is missing or malformed, binds only the extras
and shows an alert. Until install has linked `~/.config/dotfiles` on this
Mac, a marked transitional fallback reads `generated/home/resolved.json`
next to this config. To add or change an app, edit its unit's `app` block in
`manifest.json` (path, bundle_id, leader, label, icon, process, quit_*),
run `just manifest_render`, then reload Hammerspoon.

`quit_check` names a process: the quit lands on `quit_workspace` only while
that process is running, else on `quit_fallback`. The value `@occupied`
tests the workspace instead: land on `quit_workspace` while it has any
window, else on `quit_fallback`. WezTerm, Ghostty and the QuickTime extra
use it to quit to workspace B (Firefox, Chrome, Zen) first on both
profiles (fallbacks T, W and W). A quit extra can pass `app = { process,
quit_* }` instead of `cmd` to get the same handling.

## Leader system (leader.lua + actions.lua)

`hs.hotkey.modal` scaffold with one modal for the leader layer and
one per sub-group. `hs.timer.doAfter` arms an idle-exit (2 s default,
10 s for `quit` actions so SketchyBar's quit notification has room
to surface).

| Group  | Key | Count | Purpose                                          |
| ------ | --- | ----- | ------------------------------------------------ |
| open   | o   | 19    | Launch apps via `config/bin/fastopen` (registry) |
| quit   | q   | 19    | Quit apps via `config/bin/quit-app` (registry)   |
| claude | c   | 7     | Claude Desktop deep links + instances (o/q)      |
| run    | r   | 10    | Run utilities (brew, trash, mute, VPN pause, …)  |
| search | s   | 3     | Raycast extensions (Spotlight without Raycast)   |
| github | g   | 5     | GitHub URLs                                      |
| urls   | u   | 8     | Personal URLs                                    |

State transitions:

- F18 tap (Caps) and RCmd tap both call `leader.enter_leader()`.
- Group entry: `leader → sub-group`, HUD updates, idle timer re-arms.
- Action fires: `sub-group → base`, HUD hides, then either the leaf's
  shell `cmd` runs in a detached `hs.task` so a slow process can't trap
  the modal, or its Lua `fn` runs in-process under `pcall` (used by the
  `claude` group, which must drive the app's AX tree afterwards).
- Escape from sub-group → back to leader.
- Escape from leader → exit + HUD hides.
- Any unbound letter in any modal → exit + HUD hides (fail-safe).
- 2 s idle at any level → exit + HUD hides.

### Raycast or Spotlight (`s`, `r e/i`)

`actions.lua` asks the registry whether the `raycast` unit is managed
(`apps.managed(registry, 'raycast')`), never which profile it is on. Home
installs Raycast; work turns it off for Xero's open source review
(`docs/decisions/adr-20-work-open-source-review.md`).

| Keys      | With Raycast (home)              | Without Raycast (work)             |
| --------- | -------------------------------- | ---------------------------------- |
| `s → f`   | Raycast file search              | Spotlight, Files mode (`⌘2`)       |
| `s → c`   | Raycast clipboard history        | Spotlight, Clipboard mode (`⌘4`)   |
| `s → b`   | Raycast browser bookmarks        | unbound                            |
| `r → e/i` | Raycast settings export / import | unbound                            |

Spotlight has no URL scheme, so its leaves type `⌘Space`, wait 0.3 s for
the panel, then the mode key (macOS 26 browse modes: `⌘1` apps, `⌘2`
files, `⌘3` actions, `⌘4` clipboard). Clipboard history is off by default
in System Settings → Spotlight. The `run` and `search` HUD labels are
built from the bindings' `icon` fields (`apps.hud`), so unbound keys drop
out; at home they equal the static labels in `config/bin/leader-hud`, which
`check-hammerspoon` asserts.

Two more leaves follow their app the same way: `r → n` (NordVPN pause) is
bound only where `nordvpn` is managed, and `u → i` (YouTube in a private
Firefox window) only where `firefox` is. The `urls` HUD is built from the
bindings too.

### Focus restore for Raycast deeplinks (`restore_focus`)

Raycast restores focus to the previous app only when summoned via its
own hotkey. Deeplink launches (`open raycast://…`, which all leader
Raycast actions use) strand focus on dismiss — the app either stays
"active" with zero windows (no deactivation event) or macOS hands
focus one app too far back in the activation stack.

Actions flagged `restore_focus = '<AppName>'` in `actions.lua` (all 5
Raycast leaves, when Raycast is installed: `search b/c/f`, `run e/i`) arm a
restore in `leader.lua` at fire time:

- The frontmost window is captured before the command runs.
- A passive eventtap records Escape presses made while the panel app
  is frontmost (dismissal intent).
- A 100 ms `hs.timer.doEvery` poll watches the panel app's window
  count; once a window has appeared and then disappears, the panel
  was dismissed (5 s cap waiting for it to appear).
- On dismissal: a recent (<0.8 s) Escape always restores the captured
  window; otherwise restore happens only when focus is stranded (on
  the panel app, or half-active on the captured window's app). Enter
  (open a file) or a click into another app keeps that destination.

All watchers/taps stop on restore, on skip, or when a newer flagged
action re-arms.

### Cross-tool contracts

Hammerspoon shells out to these scripts with the argv they expect:

- `config/bin/{fastopen, quit-app, leader-hud, brew-update,
  empty-trash, nordvpn-pause, run-as-user, close-notifications,
  move-books, wipe-ds-store}` (move-books runs
  `config/bin/wipe-ds-store` first — same sweep as `run → w` — then
  chains into `config/bin/rename-ebooks`, then detaches
  `config/bin/book-librarian sweep --async --apply`)
- `config/sketchybar/items/leader.sh` + the
  `leader-hud show <group> [label] | hide` interface (open/quit pass the
  label `apps.lua` built)
- Group names recognised by the HUD (`leader`, `open`, `quit`,
  `claude`, `run`, `search`, `github`, `urls`)

The TextEdit quit leaf (`quit → q`) passes `--save-check Q`: if the
document has unsaved changes, `quit-app` switches to TextEdit's own
workspace `Q` (where aerospace assigns it) and fires the quit there, so
the save dialog shows on-screen instead of off on Firefox's workspace
`W`. Once the dialog resolves, it switches to `W` if TextEdit actually
quit, or stays on `Q` if cancelled.

### Claude Desktop (`c` at every level)

`c` means Claude Desktop (`com.anthropic.claudefordesktop`) in every
group, mirroring its aerospace workspace `C`: `o → c` opens, `q → c`
quits (returns to `W`), `Alt-c` jumps to it. The `claude` group no
longer opens claude.ai in Firefox; every leaf calls
`require('claude').open(<route>)` (`claude.lua`), which opens a
`claude://` deep link the desktop app handles (it launches the app if
needed, and aerospace routes the window to `C`), then leaves the cursor
ready to type:

| Leaf    | URL                                      | Lands on, cursor in            |
| ------- | ---------------------------------------- | ------------------------------ |
| `c → c` | `claude://code/new`                      | Code tab, new session          |
| `c → l` | `claude://code/continue?session=last`    | Code tab, last session         |
| `c → n` | `claude://claude.ai/new?surface=chat`    | Chat tab, new chat, composer   |
| `c → r` | `claude://claude.ai/chat`                | Chat tab, Recents, search box  |
| `c → u` | `claude://claude.ai/settings/usage`      | Settings → Usage, its search   |

#### Several instances (`c → o`, `c → q`)

The app cannot open a second copy of itself, but `open -n` starts another
process with its own window, and aerospace routes it to `C` like the
first (accordion layout, so `Alt-h` / `Alt-l` cycle between them). The
two per-instance leaves mirror `o → c` / `q → c`:

| Sequence | Meaning                             | Mechanism                                           |
| -------- | ----------------------------------- | --------------------------------------------------- |
| `c → o`  | Claude, open another, on Chat       | `claude.open_new()`: `open -n -a … <chat link>`     |
| `c → q`  | Claude, quit this instance only     | `claude.quit_one()`: graceful terminate, in-process |
| `q → c`  | Quit Claude entirely, all instances | `quit-app` loops a quit event per process           |
| `o → c`  | Open / focus Claude (unchanged)     | `fastopen /Applications/Claude.app`                 |
| Cmd-Q    | Native quit of the focused instance | unchanged                                           |

`c → o` passes the `new` chat link (`claude://claude.ai/new?surface=chat`)
beside `-n -a`, so `open` delivers it to the process it just launched and
the instance starts on the Chat tab with the composer rather than on the
app's startup page (often the Code tab). The launch-time link won over the
startup page on 4.4212.0; `hs.urlevent.openURL` could not target the new
instance, since Launch Services picks one.

`c → q` targets the frontmost instance when Claude is frontmost, else the
most recently opened one (highest pid). It posts the same `…` / `✓` / `✗`
notices on the sketchybar leader label as `quit-app`, with the surviving
count. If the quit instance was frontmost, a surviving Claude window is
focused (macOS would otherwise hand focus to the next app in the
activation order, observed landing on Firefox's `B`); if it was the last
one, focus goes to `W` like `q → c`.

**Cmd-W does not quit.** In Claude's menu Cmd-W is `File → Close Window`
and Cmd-Option-W is `Close All`: the process keeps running with zero
windows, invisible on `C`, still sharing the app's single profile
directory, and a later `c → o` starts a third process rather than reusing
it. `c → q` from any workspace picks such a windowless duplicate when it
is the newest instance, which is the cheap way to clean one up.

With several instances running, `o → c` (plain `open`) and the `claude://`
deep links go to whichever instance Launch Services resolves, so the route
leaves (`c → n`, `c → r`, …) are best used with one instance, or with the
intended one frontmost.

The URL alone cannot deliver the last column: the Recents search box is
collapsed behind a magnifier button, and the Settings overlay keeps
keyboard focus over whatever `new` navigates to underneath. Claude
Desktop has no automation API beyond `claude://`, so `claude.open()`
drives the page the way a screen reader would: it dismisses the Settings
overlay if it is up, opens the link, then polls every 0.2 s to open the
search box for `recents` or focus the composer for `new`.

How the module reads and drives the page (all learned the hard way; see
the header of `claude.lua`):

- **Walk, don't search.** Each poll is a synchronous depth-first walk
  over `AXChildren` rooted at the application element, skipping the menu
  bars (~400-1000 elements, ~50 ms). Chromium switches its web
  accessibility tree on only for a walk that reaches the window through
  the application's children; rooted at the window itself the walk sees
  ~14 NSView-level elements forever. `elementSearch` took 5-8 s per pass.
- **Click, don't `AXPress`.** Activation is a synthesized mouse click at
  the element's `AXFrame` centre, mouse position restored. `AXPress` and
  `AXFocused` writes were honoured in some sessions and silently ignored
  in others. `AXManualAccessibility` is never set; setting it on every
  poll rebuilt the tree and hid the web tree for 40 s+ after a launch.
- **Click only when safe.** A click is sent only while Claude is
  frontmost and the point is on a screen, because aerospace parks other
  workspaces' windows off-screen. If Claude stops being frontmost once
  the page is up, the poll is abandoned.
- **Timing.** Nothing is clicked within 0.6 s of a URL send (the click
  would land on the outgoing page); the magnifier is re-clicked after
  1.5 s if the box has not shown, three tries at most. Budget 10 s warm,
  30 s on a cold launch: the window exists before its web tree does, and
  the app's own startup landing page can win over the launch-time deep
  link, so the module waits for the web tree and re-sends the link once.

The labels are the contract (verified against Claude 2.26454.2; on the
installed 4.4212.0 only the composer label was re-checked); if one
changes upstream the leaf silently degrades to a plain navigation:

| Element       | Attribute       | Value                          | Role                      |
| ------------- | --------------- | ------------------------------ | ------------------------- |
| `AXButton`    | `AXDescription` | `Search your activity`         | Recents magnifier         |
| `AXTextField` | `AXDescription` | `Search your activity`         | Recents search box        |
| `AXTextArea`  | `AXDescription` | `Write your prompt to Claude`  | chat composer             |
| `AXTextField` | `AXDescription` | `Search settings`              | Settings overlay present  |
| `AXButton`    | `AXDescription` | `Close`                        | Settings overlay close    |

The search box is matched by description, not its `Search recents...`
placeholder, which vanishes once anything is typed.

Set `require('claude').debug = true` and read `_G._claude_log` to see
the step timeline when a leaf stops landing focus; `require('claude').stop()`
cancels an in-flight poll.

Routes were read from the app's URL dispatcher (Claude 2.26454.2) and
fired live: `claude.ai/new` and `code/*` are the Dock-menu links,
`claude.ai/chat` with no conversation id falls through to `/recents`,
and `claude.ai/settings/*` passes straight through. Also available but
not bound: `claude.ai/chat/<uuid>` (one conversation),
`claude.ai/project` (projects list), `code/search`, and a `q=` parameter
on `new` that pre-fills the prompt.

`quit-app Claude` anchors its process match to the bundle executable
(`/Applications/Claude.app/Contents/MacOS/Claude$`): a plain `pgrep -xi
claude` also matches every running `claude` CLI process, so the quit
would never observe the exit and time out after 10 s. Because the quit
Apple Event is addressed by name and only one instance honours it,
`quit-app` sends one per round until no process matches (SIGTERM fallback
on a round with no progress), so `q → c` ends every instance.

### NordVPN pause / resume (`run → n`, nordvpn.lua)

`n` means NordVPN in every group: `o → n` opens, `q → n` quits,
`r → n` toggles secured ⇄ not secured from the live state: connected →
pause (15 min); paused → resume; disconnected → quick-connect (same
"Secure my connection" button). The
app has no CLI or AppleScript dictionary, so `nordvpn.lua` reads the
connection card's AXIdentifiers through `hs.axuielement` and presses
the button without focusing the window (no workspace switch):

| Identifier                           | Text                                     | Present when          |
| ------------------------------------ | ---------------------------------------- | --------------------- |
| `connectionCardImmediatePauseButton` | Pause for 15 min                         | connected             |
| `connectionCardActionButton`         | Secure my connection                     | paused / disconnected |
| `toastHeader`                        | Paused / VPN connection resumes in mm:ss | paused only           |

The module only presses and reports (`state`, `remaining`, `pause`,
`resume`, `toggle`); `config/bin/nordvpn-pause` calls it via `hs -c`,
polls for the new state, and posts the ⏸/▶ notice on the sketchybar
leader label. Keep each Lua entry point sub-second — `hs.ipc` times out
at ~3 s. Verified against NordVPN 10.12.0 (sideload build).

### Maps from home (`urls → m`)

Opens Google Maps driving directions with the origin pre-filled and the
destination empty, so the page lands on Maps' own search box (venue
suggestions as you type). The URL is the documented Maps URL API form
(`maps/dir/?api=1&origin=…&travelmode=driving`) — no feature ids,
viewport or tracking params.

The street address is **not** in this repo (it is public). It lives in
Hammerspoon's settings store (`hs.settings`, persisted in Hammerspoon's
own preferences plist). One-time setup per machine, then reload:

```sh
hs -c "hs.settings.set('home_address', '<street address>')" </dev/null
hs -c "hs.reload()" </dev/null
```

`actions.lua` reads the setting at load time (`maps_from_home()`). When
unset, the leaf still opens Maps with no origin and logs a warning to
the Hammerspoon console.

## hidutil LaunchAgent

`launchagents/com.local.hidutil-remap.plist` is symlinked to
`~/Library/LaunchAgents/` by dotbot. `RunAtLoad=true`, no `KeepAlive`
(hidutil is one-shot — a `KeepAlive` would crash-loop).

Payload remaps (v1):

- **Caps Lock → F18** — the only mapping included today. Required
  so `taphold.lua` can intercept the Caps tap-hold via `hs.eventtap`
  (firmware Caps Lock is invisible to event taps).

F-row remaps (F1–F12 → media keys) are **deliberately not included**
in v1. The Apple-vendor codes for Spotlight, Dictation, and Do Not
Disturb are not reliably mappable through `hidutil`'s standard
`UserKeyMapping` schema. macOS's native F-row behaviour covers most
of the parity (brightness, Mission Control, prev/play/next, mute,
volume); add specific entries once the exact codes are verified on
the installed macOS version (Apple TN2450 + `hidutil property --get
UserKeyMapping`).

`hs.usb.watcher` re-fires the agent on USB attach/detach (see
taphold.lua). On long-uptime drift, a manual nudge is also:

```sh
launchctl kickstart -k "gui/$(id -u)/com.local.hidutil-remap"
```

## Reload

| Trigger                                     | Effect                                       |
| ------------------------------------------- | -------------------------------------------- |
| Save any `config/hammerspoon/*.lua` in nvim | `hs -c "hs.reload()"` (BufWritePost autocmd) |
| Manual reload                               | `hs -c "hs.reload()"`                        |
| `RCmd → r → r` (leader: run → reload-hs)    | `hs.reload()`                                |

`hs.reload()` is in-process — no daemon, no sudo, no password prompt,
no SecureInput-while-typing risk.

## Persistence across reboot

All of the following survive reboot automatically:

- **Hammerspoon auto-launches** — `hs.autoLaunch(true)` in `init.lua`
  registers a macOS Login Item. `scripts/setup/setup-hammerspoon`
  asserts the same via the `hs` CLI as belt-and-suspenders, in case
  `init.lua` hasn't loaded yet (Accessibility grant pending).
- **Caps → F18 mapping** — `com.local.hidutil-remap` LaunchAgent has
  `RunAtLoad=true` and re-applies the `hidutil` property at every login.
  It's a one-shot setter, so `launchctl print` showing
  `state = not running` is normal — `hidutil` exits after applying.
- **XDG config path** — the `defaults write org.hammerspoon.Hammerspoon
  MJConfigFile …` value persists in user defaults.
- **Accessibility grant** — sits in the per-user macOS TCC database.
- **eventtaps (leader + tap-hold)** — re-installed by `init.lua` on
  every Hammerspoon launch (which the auto-launch entry triggers).

## Manual setup steps (cannot be automated)

- **Accessibility grant**: System Settings → Privacy & Security →
  Accessibility → enable Hammerspoon. Required to capture key events.
  Granted once; survives Hammerspoon upgrades.
- **fn key behaviour**: System Settings → Keyboard → "Press 🌐 key to" →
  set to **Do Nothing** (default is "Show Emoji & Symbols", which
  hijacks the fn key). Required for native `fn + Backspace →
  ForwardDelete`.
- **Home address for `urls → m`**: `hs -c "hs.settings.set('home_address',
  '<street address>')"` then `hs -c "hs.reload()"` (see "Maps from home").
  Kept out of git on purpose.

## Hammerspoon API surfaces used

`hs.hotkey.modal`, `hs.timer.doAfter`, `hs.timer.doEvery`,
`hs.eventtap`, `hs.eventtap.event.newKeyEvent`,
`hs.eventtap.checkKeyboardModifiers`, `hs.eventtap.keyStroke`,
`hs.usb.watcher`, `hs.task`, `hs.notify`, `hs.keycodes.map`,
`hs.window`, `hs.application`, `hs.settings`, `hs.http.encodeForQuery`,
`hs.axuielement`, `hs.urlevent`.

Validate field names against the installed version's docs before
adding new code paths — Hammerspoon renames between point releases
(field renames in `hs.hotkey.modal` happened between 0.9 → 1.0).
