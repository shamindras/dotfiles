-- actions.lua — leader action table
--
-- Each leaf is { key, label, cmd | fn, idle? }:
--   key   — single character bound inside the sub-modal
--   label — short name surfaced in errors / hs.console (not the HUD label;
--           HUD labels come from config/bin/leader-hud, except open/quit,
--           whose labels apps.lua builds from the registry)
--   cmd   — shell command appended to "$HOME/.config/bin/"
--   fn    — Lua function run in-process instead of a shell command (used
--           where the action must drive an app's AX tree afterwards)
--   idle  — optional override of the 2s timeout. Quit actions use 10s to let
--           sketchybar's quit notification finish drawing before another
--           leader sequence stomps it.
--   restore_focus — optional app name (e.g. 'Raycast'); re-focus the
--           pre-action window once that app's panel is dismissed
--           (deeplink-launched panels don't restore focus — see leader.lua).

local M = {}

-- {{{ Helpers

-- Wrap a leader-hud-relative bin invocation. Most actions follow the same
-- form: layer-switch → hud hide → shell out. The Lua table only holds the
-- shell-out half; leader.lua appends the layer-switch + hud-hide.
local function bin(cmd)
  return '$HOME/.config/bin/' .. cmd
end

-- run-as-user prefix for actions that need to escape Hammerspoon's user
-- context to invoke something like /usr/bin/open via the console user.
-- Hammerspoon already runs as the console user, so this is a no-op
-- wrapper; the indirection stays because config/bin/leader-hud + friends
-- still rely on $SUDO_USER detection.
local function as_user(cmd)
  return bin('run-as-user ') .. cmd
end

local function url(u)
  return as_user("/usr/bin/open '" .. u .. "'")
end

-- Google Maps driving directions from home, destination left empty so the
-- page opens on Maps' own search box (venue suggestions as you type). The
-- street address lives in Hammerspoon's settings store, not this (public)
-- repo — set it once, then hs.reload():
--   hs -c "hs.settings.set('home_address', '<street address>')"
-- Unset → the page still opens, with no origin (Maps falls back to the
-- current location) and a console warning.
local MAPS_DIR = 'https://www.google.com/maps/dir/?api=1&travelmode=driving'

local function maps_from_home()
  local home = hs.settings.get('home_address')
  if not home or home == '' then
    print("actions.lua: hs.settings 'home_address' unset — urls → m opens Maps without an origin")
    return url(MAPS_DIR)
  end
  return url(MAPS_DIR .. '&origin=' .. hs.http.encodeForQuery(home))
end

-- }}}

-- {{{ Groups: o — open apps, q — quit apps (from the app registry)

-- Built by apps.lua from resolved.json (manifest.json app blocks rendered
-- per profile): one open + quit leaf per app the profile has, keyed by its
-- leader key. Only the two non-app leaves on key 9 stay hand-written here.
local QUIT_IDLE = 10000

local open_bindings, quit_bindings, open_hud, quit_hud, registry = require('apps').load({
  bin = bin,
  as_user = as_user,
  extras = {
    open = { { key = '9', label = 'ipad-mirror', cmd = bin('ipad-mirror'), icon = '󰍹' } },
    quit = {
      {
        key = '9',
        label = 'QuickTime Player',
        app = {
          process = 'QuickTime Player',
          quit_workspace = 'B',
          quit_check = '@occupied',
          quit_fallback = 'W',
        },
        icon = '󰍹',
      },
    },
  },
})

M.open = { group_name = 'open', bindings = open_bindings }
M.quit = { group_name = 'quit', bindings = quit_bindings }

-- }}}

-- {{{ Group: c — Claude Desktop deep links

-- Route leaves open a claude:// URL in Claude Desktop (launches the app if
-- needed; aerospace routes its window to workspace C) via claude.lua,
-- which also dismisses the Settings overlay first and, for recents,
-- expands and focuses the search box. URLs live in claude.lua.
--
-- o / q are the per-instance pair mirroring o → c / q → c: the app cannot
-- open a second instance from inside, so c → o runs `open -n` with the
-- chat link (always a fresh process on the Chat tab, lands on C next to
-- the others) and c → q quits only the frontmost (else newest) instance;
-- q → c quits them all. q takes the quit group's idle override so the
-- sketchybar notice has room.
local function claude(route)
  return function()
    require('claude').open(route)
  end
end

M.claude = {
  group_name = 'claude',
  bindings = {
    { key = 'c', label = 'code-new', fn = claude('code_new') },
    { key = 'l', label = 'code-last', fn = claude('code_last') },
    { key = 'n', label = 'new', fn = claude('new') },
    {
      key = 'o',
      label = 'open-new',
      fn = function()
        require('claude').open_new()
      end,
    },
    {
      key = 'q',
      label = 'quit-one',
      fn = function()
        require('claude').quit_one()
      end,
      idle = QUIT_IDLE,
    },
    { key = 'r', label = 'recents', fn = claude('recents') },
    { key = 'u', label = 'usage', fn = claude('usage') },
  },
}

-- }}}

-- {{{ Raycast or Spotlight

-- Raycast where this Mac's profile installs it (home), Spotlight where it
-- doesn't (work). The registry says which; the code never asks the profile.
-- Raycast-only leaves (bookmarks, settings export/import) are left unbound
-- without Raycast: `false` entries are dropped by only().
local raycast = require('apps').managed(registry, 'raycast')
local nordvpn = require('apps').managed(registry, 'nordvpn')
local firefox = require('apps').managed(registry, 'firefox')

local function only(list)
  local out = {}
  for i = 1, #list do
    if list[i] then
      table.insert(out, list[i])
    end
  end
  return out
end

-- Open Spotlight, then switch it to one of its browse modes (macOS 26):
-- ⌘1 apps, ⌘2 files, ⌘3 actions, ⌘4 clipboard. Spotlight has no URL
-- scheme, so this types its own shortcuts; the delay lets the panel open.
local function spotlight(mode_key)
  return function()
    hs.eventtap.keyStroke({ 'cmd' }, 'space', 0)
    hs.timer.doAfter(0.3, function()
      hs.eventtap.keyStroke({ 'cmd' }, mode_key, 0)
    end)
  end
end

-- }}}

-- {{{ Group: r — run utilities

M.run = {
  group_name = 'run',
  bindings = only({
    { key = 'b', icon = '󰏗', label = 'brew-update', cmd = bin('brew-update') },
    { key = 'c', icon = '󰂜', label = 'close-notifications', cmd = as_user('$HOME/.config/bin/close-notifications') },
    raycast and {
      key = 'e',
      icon = '󰈻',
      label = 'raycast-export',
      cmd = url('raycast://extensions/raycast/raycast/export-settings-data'),
      restore_focus = 'Raycast',
    },
    raycast and {
      key = 'i',
      icon = '󰈔',
      label = 'raycast-import',
      cmd = url('raycast://extensions/raycast/raycast/import-settings-data'),
      restore_focus = 'Raycast',
    },
    -- Wipe .DS_Store (same as r → w), normalize epub filenames, then sweep
    -- Downloads into the books library
    -- (config/bin/{move-books,wipe-ds-store,rename-ebooks}).
    { key = 'm', icon = '󰉏', label = 'move-books', cmd = as_user(bin('move-books')) },
    -- Pause (15 min) ⇄ resume NordVPN without touching its window. `n` is
    -- NordVPN in every group: o→n opens, q→n quits, r→n pauses/resumes.
    -- Same idle override as quit: the sketchybar ⏸/▶ notice needs room.
    nordvpn
      and { key = 'n', icon = '󰤨', label = 'nordvpn-pause', cmd = bin('nordvpn-pause toggle'), idle = QUIT_IDLE },
    { key = 'r', icon = '󰑓', label = 'reload-hs', cmd = '/opt/homebrew/bin/hs -c "hs.reload()"' },
    { key = 't', icon = '󰩹', label = 'empty-trash', cmd = bin('empty-trash') },
    {
      key = 'u',
      icon = '󰖁',
      label = 'toggle-mute',
      cmd = as_user(
        "osascript -e 'set curVolume to get volume settings' "
          .. "-e 'if output muted of curVolume is false then' "
          .. "-e 'set volume with output muted' "
          .. "-e 'else' "
          .. "-e 'set volume without output muted' "
          .. "-e 'end if'"
      ),
    },
    { key = 'w', icon = '󰛌', label = 'wipe-ds-store', cmd = as_user(bin('wipe-ds-store')) },
  }),
}

-- }}}

-- {{{ Group: s — search (Raycast, or Spotlight without it)

M.search = {
  group_name = 'search',
  bindings = raycast and {
    {
      key = 'b',
      icon = '󰃀',
      label = 'bookmarks',
      cmd = url('raycast://extensions/raycast/browser-bookmarks/index'),
      restore_focus = 'Raycast',
    },
    {
      key = 'c',
      icon = '󰅇',
      label = 'clipboard',
      cmd = url('raycast://extensions/raycast/clipboard-history/clipboard-history'),
      restore_focus = 'Raycast',
    },
    {
      key = 'f',
      icon = '󰈞',
      label = 'files',
      cmd = url('raycast://extensions/raycast/file-search/search-files'),
      restore_focus = 'Raycast',
    },
  } or {
    { key = 'c', icon = '󰅇', label = 'spotlight-clipboard', fn = spotlight('4') },
    { key = 'f', icon = '󰈞', label = 'spotlight-files', fn = spotlight('2') },
  },
}

-- }}}

-- {{{ Group: g — GitHub URLs

M.github = {
  group_name = 'github',
  bindings = {
    { key = 'b', label = 'blog', cmd = url('https://github.com/shamindras/ss_personal_website') },
    { key = 'c', label = 'codebox', cmd = url('https://github.com/shamindras/codebox') },
    { key = 'd', label = 'dotfiles', cmd = url('https://github.com/shamindras/dotfiles') },
    { key = 'g', label = 'profile', cmd = url('https://github.com/shamindras') },
    { key = 'n', label = 'nvim', cmd = url('https://github.com/shamindras/dotfiles/tree/main/config/nvim') },
  },
}

-- }}}

-- {{{ Group: u — personal URLs

M.urls = {
  group_name = 'urls',
  bindings = only({
    { key = 'a', icon = '', label = 'amazon-orders', cmd = url('https://www.amazon.com.au/gp/css/order-history') },
    { key = 'b', icon = '󰖟', label = 'writing', cmd = url('https://www.shamindras.com/writing/') },
    { key = 'h', icon = '󰋜', label = 'homepage', cmd = url('https://www.shamindras.com/') },
    -- Private-window Firefox (no run-as-user wrapper around -na args; let
    -- /usr/bin/open invoke it directly via the user context wrapper).
    firefox and {
      key = 'i',
      icon = '󰗃',
      label = 'youtube',
      cmd = as_user("/usr/bin/open -na Firefox --args -private-window 'https://youtube.com'"),
    },
    { key = 'k', icon = '󰷐', label = 'google-keep', cmd = url('https://keep.google.com/u/0/') },
    { key = 'l', icon = '󰌻', label = 'linkedin', cmd = url('https://www.linkedin.com/in/shamindras') },
    { key = 'm', icon = '󰍎', label = 'maps-from-home', cmd = maps_from_home() },
    {
      key = 'w',
      icon = '󰖙',
      label = 'hawthorn-weather',
      cmd = url('https://www.google.com/search?q=hawthorn+vic+weather'),
    },
  }),
}

-- }}}

-- {{{ Top-level leader: maps single letter → sub-group

-- Every other letter in the leader layer falls back to "return to base +
-- hide HUD", which leader.lua handles via the unbound-key fallback so we
-- do not enumerate it here.
M.leader_groups = {
  { key = 'o', name = 'open', target = M.open, hud = open_hud },
  { key = 'q', name = 'quit', target = M.quit, hud = quit_hud },
  { key = 'c', name = 'claude', target = M.claude },
  { key = 'r', name = 'run', target = M.run, hud = require('apps').hud('(r)▸', M.run.bindings) },
  { key = 's', name = 'search', target = M.search, hud = require('apps').hud('(s)▸', M.search.bindings) },
  { key = 'g', name = 'github', target = M.github },
  { key = 'u', name = 'urls', target = M.urls, hud = require('apps').hud('(u)▸', M.urls.bindings) },
}

-- }}}

return M
