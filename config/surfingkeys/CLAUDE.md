# Surfingkeys Configuration

- **Docs**: https://github.com/brookhong/Surfingkeys
- **Installed version**: N/A (browser extension, installed in each browser by hand)

## File Structure

| File                                        | Purpose                                                 |
| ------------------------------------------- | ------------------------------------------------------- |
| `surfingkeys-config.js`                     | Keybindings and omnibar settings (the one file to edit) |
| `generated/<profile>/surfingkeys-config.js` | Rendered copy per profile; paste this one (see below)   |

## Per-profile copy

`just manifest_render` writes `generated/<profile>/surfingkeys-config.js` from
`surfingkeys-config.js` (`docs/decisions/adr-21-surfingkeys-per-profile.md`).
The block between `// BEGIN manifest: personal search engines` and
`// END manifest: personal search engines` is kept only where the profile sets
`personal_search_engines` in `manifest.json`:

| Profile | `personal_search_engines` | Personal block (libgen `l`, Anna's Archive `n`, softarchive `s`, `Ctrl-l/n/s`) |
| ------- | ------------------------- | ------------------------------------------------------------------------------ |
| home    | `true`                    | kept (the copy equals the source plus a header)                                |
| work    | `false`                   | left out                                                                       |

Keep anything home-only inside the markers, and run `just manifest_render`
after every edit (`just manifest_check` fails while a copy is stale).

## Key Settings

- **Omnibar**: middle position, 10 max results
- **Tab navigation**: h/l for prev/next (Vimium-style)
- **Tab reorder**: `<` and `>` for left/right
- **Link hints**: Ctrl-F for safe mode on macOS
- **Rich hints**: 100ms delay for multi-key sequences

## Video Site Key Unmapping

A `baseVideoUnmapKeys` constant (`['f', 'm']`) defines common keys unmapped
on all video sites so native player shortcuts work. Sites with extra player
keys spread the base and append their own:

| Key set                                    | Keys                    | Sites                                                                                         |
| ------------------------------------------ | ----------------------- | --------------------------------------------------------------------------------------------- |
| `baseVideoUnmapKeys`                           | `['f', 'm']`              | Netflix, Amazon, Prime Video, HiAnime, AniCrush, Peacock, Paramount+, Dailymotion, iView ABC |
| `[...baseVideoUnmapKeys, 't', 'c']`           | `['f', 'm', 't', 'c']`   | YouTube                                                                                       |
| `[...baseVideoUnmapKeys, 't', 'c', 'w']`     | `['f', 'm', 't', 'c', 'w']` | Bilibili                                                                                   |
| `[...baseVideoUnmapKeys, 'c', 'j', 'k']`     | `['f', 'm', 'c', 'j', 'k']` | Crunchyroll                                                                                |
| `[...baseVideoUnmapKeys, 'a', 'c']`          | `['f', 'm', 'a', 'c']`   | SBS On Demand (`sbs.com.au/ondemand` only; a = audio description, c = subtitles)             |

## Site-Specific Key Unmapping (Non-Video)

| Site               | Keys unmapped   | Section          |
| ------------------ | --------------- | ---------------- |
| `mail.google.com`  | `a,b,c,e,f,g,j,k,m,r,v,x,X,/` | Google Services |
| `docs.google.com`  | `p,m,/`         | Google Services  |
| `calendar.google.com` | `d,m`        | Google Services  |
| `drive.google.com` | `/`             | Google Services  |
| `duckduckgo.com`   | `/`             | Other Sites      |
| `containerstore.com` | `p`           | Other Sites      |
| `walmart.wd5.myworkdayjobs.com` | `b,m,p` | Other Sites |
| `shamindras.com`   | `f`             | Other Sites      |
| `localhost:\d+` (marimo) | see Marimo Notebooks section below | Marimo Notebooks |

## Gmail Shortcuts

### Navigation (`ag` prefix — go to view)

Auto-detects account number from URL (`/u/0/`, `/u/1/`, etc.) via `gmailNavigate()`.

| Shortcut | View      | Mnemonic      |
| -------- | --------- | ------------- |
| `aga`    | all mail  | **a**ll       |
| `agd`    | drafts    | **d**rafts    |
| `agi`    | inbox     | **i**nbox     |
| `agr`    | starred   | sta**r**red   |
| `ags`    | scheduled | **s**cheduled |
| `agt`    | sent      | sen**t**      |
| `agz`    | snoozed   | snoo**z**ed   |

### Actions (`ar` prefix — perform action)

| Shortcut | Action    | Mnemonic                         |
| -------- | --------- | -------------------------------- |
| `ara`    | reply all | **a**ction → **r**eply → **a**ll |

## Marimo Notebooks

marimo uses vim-style keybindings when `[keymap].preset = "vim"` is set in
`marimo.toml`. SK auto-disables inside focused cells, but its default
bindings fire in marimo's **command mode** (no cell focused). The config
surgically unmaps conflicting keys on any `localhost:\d+` URL — covers the
default port `2718` and any custom `--port` override. The unmaps run inside
a runtime conditional (`if (/^localhost:\d+$/.test(window.location.host))`)
rather than `api.unmap(key, domain)`, because domain-scoped unmap is only
reliable for built-in mappings — several of these keys are custom `mapkey`
bindings from this same config (`f`, `F`, `o`, `ym`, …).

Two constants drive the unmap:

| Constant                | Keys unmapped                                            | Reason                               |
| ----------------------- | -------------------------------------------------------- | ------------------------------------ |
| `marimoUnmapKeys`       | `a, b, d, f, F, j, k, m, u, G, /, ?, ym, ya, yf, yp, yM, o, O` | marimo command-mode + hints + yank/omnibar |
| `marimoCtrlUnmapKeys`   | `<Ctrl-b/g/k/l/m/n/s/w/y/z/e/q/d/t/x>`                   | SK search-engine shortcuts           |

**Kept active on marimo pages**: tab/history navigation (`h`, `l`, `H`,
`L`, `gh`, `gl`, `t`, `T`, `zz`, `zh`, `zl`, `J`, `K`), tab reorder
(`<`, `>`), and **link hints via `gf` / `Ctrl-f`** — link hints are how
you focus a marimo cell from a cold notebook load (marimo has no
keyboard-only "focus first cell" path; an SK hint over a CodeMirror
editor lets you click into one). `f` and `F` themselves are unmapped
since they are not marimo-native and shadow nothing useful there.

> **Why not `af`?** SK's default `af` (link hints in active new tab) is
> a chord starting with `a`, but `a` is unmapped on marimo (collides
> with marimo's "add cell above"). Use `gf` (hints in new tab) or
> `Ctrl-f` (hints in current tab) instead.

**Out of scope** (deferred; add if needed): `127.0.0.1:\d+`, `marimo.app`
(WASM playground).

## Loading into the browser

Nothing syncs the file into the extension; paste it by hand on each Mac
after a change. Use the profile's copy: Firefox at home, Chrome at work.

1. On any page press `;e` to open the Surfingkeys settings, and switch to
   Advanced mode.
2. Replace the settings box with
   `generated/<profile>/surfingkeys-config.js` (for example
   `pbcopy < generated/work/surfingkeys-config.js`), then Save.

Chrome only (Manifest V3):

- **Allow User Scripts** on the extension's Details page
  (`chrome://extensions`) lets the pasted code run (older Chrome: Developer
  mode). If settings save but the keys do not change, check this first.
- **Allow in Incognito** on the same page, so `;i` windows get the keys.
- Chrome opens PDFs in Surfingkeys' own viewer; `;s` toggles back to
  Chrome's.
- `chrome://` pages, the Chrome Web Store and the new tab page never run
  extensions.

## Development Notes

- JavaScript config; Vimium-compatible mappings for consistency
