# Neovim Configuration

## Overview

Neovim editor config with lazy.nvim plugin manager, ~29 plugins, leader-based
keymaps, and deep cross-tool integration (tmux, aerospace, lazygit, zk).

- **Docs**: https://neovim.io/doc/
- **Installed version**: NVIM v0.13.0 (verified 2026-12-26)
- **Lua conventions**: `.claude/conventions/lua.md`

## Architecture

### File Structure

```
config/nvim/
├── init.lua                          # Entry point: leader key, lazy.nvim setup
├── lazy-lock.json                    # Plugin version lockfile (~29 plugins)
├── after/
│   └── queries/markdown/
│       └── textobjects.scm           # Custom section text object (@section.outer/inner)
├── ftplugin/
│   ├── markdown.lua                  # Buffer-local md settings, highlights, heading ops, zk keymaps
│   └── markdown_folds.lua            # Fold cycling (zv/zj/zk) + auto-collapse on load
├── lua/shamindras/
│   ├── util/
│   │   ├── markdown.lua              # Shared treesitter helpers (headings, folds, section ops)
│   │   ├── slug.lua                  # Title <-> slug helpers shared by zk ideas and scratch notes
│   │   ├── links.lua                 # Open local markdown links in nvim, cursor restored (<CR>, <leader>xo)
│   │   ├── books.lua                 # books.bib reader for zk book notes: parse, link label, title case
│   │   ├── file.lua                  # rename_to / rename_prompt (behind <leader>br and <leader>nr)
│   │   ├── essays.lua                # shamindras.com posts: new, open, preview, prose check
│   │   ├── scratch.lua               # Markdown scratch notes: create, pick, rename, promote, delete
│   │   └── themes.lua                # Theme registry (plugins, palettes, setup opts, separator colors)
│   ├── core/
│   │   ├── options.lua               # Editor settings (12 fold sections)
│   │   ├── keymaps.lua               # ~400 lines of leader-based keymaps
│   │   ├── autocmds.lua              # ~295 lines (format, tool restarts, marker fold auto-collapse, help vsplit, large file detect)
│   │   └── lazy-bootstrap.lua        # Auto-downloads lazy.nvim if missing
│   └── plugins/
│       ├── lspconfig.lua             # LSP + Mason (lazydev, blink.cmp capabilities)
│       ├── blink.lua                 # Completion (blink.cmp + LuaSnip)
│       ├── conform.lua               # Multi-tool formatter
│       ├── nvim-lint.lua             # Multi-tool linter (100ms debounce)
│       ├── treesitter.lua            # Syntax highlighting + text objects
│       ├── colorscheme.lua           # 7-plugin theme registry (13 variants, dark-to-light)
│       ├── snacks/
│       │   ├── init.lua              # Fuzzy finder, lazygit, buffer delete
│       │   └── pickers.lua           # Custom Snacks picker configs (fd, rg, ivy, todo, colorscheme)
│       ├── zk.lua                    # Zettelkasten integration
│       ├── scratch.lua               # Virtual spec: <leader>n* keymaps over util/scratch.lua
│       ├── essays.lua                # Virtual spec: <leader>e* keymaps over util/essays.lua
│       ├── markdown.lua              # Markdown editing (tadmccorkle/markdown.nvim)
│       ├── render-markdown.lua       # In-buffer markdown rendering
│       ├── mini.lua                  # Single mini.nvim spec (12 modules)
│       ├── flash.nvim                # Enhanced f/t motion
│       ├── smart-splits.lua          # Tmux-aware splits (C-hjkl nav, resize, swap)
│       └── noice.lua                 # Cmdline popup
└── spell/
    └── en.utf-8.add*                 # Custom spell dictionary
```

### Key Patterns

- **Plugin manager**: lazy.nvim with `defaults = { lazy = true }` and event/keys-based loading
- **Namespace**: `shamindras.core` (base) + `shamindras.plugins` (specs)
- **Leader key**: Space (set before plugin load in `init.lua`)
- **State**: colorscheme persisted to `~/.local/state/nvim/colorscheme_state.txt`
- **Fold markers**: `-- {{{ Descriptive Name` / `-- }}}` in all Lua config files (>20 lines)

### Keymap Organization

| Prefix       | Scope                                                        |
| ------------ | ------------------------------------------------------------ |
| `<leader>b`  | Buffer ops (delete, yank, write, rename, chmod, copy path)   |
| `<leader>c`  | Code/LSP (definition, references, actions, rename, format)   |
| `<leader>d`  | Delete to black hole (depth-1 allow-list)                    |
| `<leader>e`  | Essays: shamindras.com posts (new, open, preview, prose)     |
| `<leader>f`  | Find (files, buffers, colorscheme, mini.files explorer)      |
| `<leader>i`  | Insert (blank lines above/below)                             |
| `<leader>k`  | Zettelkasten (daily, idea, book, search, grep, backlinks)    |
| `<leader>m`  | Markdown ops (checkbox, TOC, list, heading promote/demote)   |
| `<leader>n`  | Note scratch (new, find, grep, last, rename, promote, delete) |
| `<leader>q`  | Quit (save-all-and-exit, force-quit-all)                     |
| `<leader>s`  | Search (grep, diagnostics, todo, command history, replace)   |
| `<leader>t`  | Toggle (line numbers, spell, theme, cursorword, hipatterns, inlay hints, render-markdown) |
| `<leader>v`  | Version control (lazygit)                                    |
| `<leader>w`  | Window (split, equalize, maximize, resize, swap)             |
| `<leader>x`  | Execute (Lua line/visual/buffer, open URL or note, increment/decrement, case toggle) |

Depth-1 allow-list (bindings that terminate at `<leader>X`):
`<leader>d`, `<leader>y`, `<leader>Y`, `<leader>p` (v-mode), `<leader><space>`.
These consume a top-level letter but have no sub-namespace — justified by
frequency of use and no competing children.

#### Keymap colocation rule

Plugin-dependent keymaps live in the plugin's lazy.nvim spec (`keys` array
or `config` function), not in `core/keymaps.lua`. Keymaps with a real
native fallback live in `core/keymaps.lua`. Exception: `<leader>ti` (inlay
hints toggle) is defined in `lspconfig.lua`'s `LspAttach` callback because
it requires an LSP capability check, even though it's in the `<leader>t`
namespace.

#### mini.clue description style

- Leader bindings: `[x]prefix [y]key description` (bracket the mnemonic letters)
- Group labels: `+[x]scope` (plus sign, single word)
- Non-leader bindings: plain `Verb Object (Context)` (title case)
- No namespace prefixes (`LSP:`, `Git:`) — the group label handles context
- Title case, no trailing punctuation
- Consistent verbs: Find (pickers), Search (grep/filter), Toggle (on/off), Execute (run)

#### Native 0.12 LSP defaults — not adopted

The `<leader>c*` set deliberately supersedes nvim 0.11+'s default `gr*` LSP
keymaps (`grn`, `gra`, `grr`, `gri`) because mini.operators owns the `gr*`
prefix for g[r]eplace, g[x]exchange, etc. If mini.operators is ever removed,
revisit adopting the native defaults.

### Plugin Categories

**Completion & LSP**: nvim-lspconfig, mason.nvim, blink.cmp, LuaSnip, conform.nvim, nvim-lint, lazydev.nvim
**Finding & Navigation**: snacks.nvim (pickers, lazygit, bufdelete), flash.nvim, smart-splits.nvim, mini.files
**Syntax & Editing**: treesitter, mini.ai, mini.surround, mini.pairs, mini.move (built-in `gc`/`gcc` for commenting)
**Appearance**: mini.statusline, mini.notify, mini.icons, mini.clue, mini.cursorword, mini.hipatterns, noice.nvim
**Markdown**: markdown.nvim (editing/motions), render-markdown.nvim (rendering), marksman (LSP, non-zk files)
**Special**: zk-nvim (notes)

## Scratch Notes (`<leader>n`)

Low-latency markdown scratchpads: plain `.md` files in
`$NOTES_DIR/scratch`, a **sibling** of the zk
notebook (never inside it, so the zk index and `<leader>k*` stay clean;
marksman is the LSP that attaches). Logic in `util/scratch.lua`, keymaps in
`plugins/scratch.lua` (virtual lazy spec depending on snacks + zk-nvim).
Shell twin: `~/.config/bin/scratch-new` (zsh `ns`, tmux `prefix O s` /
`CMD+S`, sesh `scratch` session, alias `ss`).

One prompt, two outcomes (cursor lands on line 3 in insert mode either way):

| Input at `Scratch title:` | File                    | Line 1          |
| ------------------------- | ----------------------- | --------------- |
| Enter (empty) or Esc      | `2026-10-31-143205.md`  | `# `            |
| `api design`              | `api-design.md`         | `# Api Design`  |
| Ctrl-C                    | nothing                 | nothing         |

`vim.fn.input` cannot tell Esc from an empty Enter, so both take the
timestamp path. An existing `<slug>.md` is opened, never overwritten.

| Key          | Action                                                                 |
| ------------ | ---------------------------------------------------------------------- |
| `<leader>nn` | New scratch (prompt, Enter = timestamp)                                |
| `<leader>nf` | Find: Snacks picker, newest first, first H1 as label + relative age    |
| `<leader>ng` | Grep the scratch directory                                             |
| `<leader>nl` | Open the newest scratch                                                |
| `<leader>nr` | Rename the current scratch to the slug of its H1 (writes first)        |
| `<leader>np` | Promote to a zk idea (`ideas/`, H1 as title, body appended), delete scratch |
| `<leader>nd` | Delete the current scratch (confirm), then open the picker             |

`nr`, `np`, `nd` act only on buffers inside the scratch directory.
Slug rule (one definition, two implementations kept in step):
`util/slug.lua` and `config/bin/scratch-new` — see `config/zsh/CLAUDE.md`
§ Scratch slug rule.

## Book Notes (`<leader>kb`)

Cite a book from the library in a zk note. `<leader>kb` (`:ZkBook`) opens a
Snacks picker over `$DROPBOX_BOOKS_DIR/books.bib`; Enter creates
`books/<stem>.md` in the notebook when it is missing and inserts
`[Bressoud (1989)](../books/<stem>)` after the cursor. The current buffer
never changes; `<CR>` on the link opens the book note.

- Note title: the label, then the book's title, so author searches find it:
  `Bressoud (1989): Factorization and Primality Testing`. A byline under the
  H1 names every author, the publisher and the year.
- Logic: `util/books.lua` (bib parsing, label, title, byline; no picker or zk
  dependency) and the Book Notes fold in `plugins/zk.lua`.
- `books.bib` fields read: `author`, `title`, `subtitle`, `year`, `volume`,
  `edition`, `publisher`, `isbn`. BibTeX case-protection braces are removed;
  a volume is appended to the title (`…, Vol. 2`); the subtitle is searched
  and previewed but kept out of the note title.
- Picker rows: `●` when the book already has a note, the label, the title,
  then authors and publisher dimmed; the search also matches the stem and
  publisher. The preview pane shows every bib field, the file found in the
  library, the note status and the link that Enter inserts.
- Label: one author `Bressoud (1989)`, two `Abadir and Magnus (2005)`, three
  or more `Bittelli et al. (2022)`.
- Works only in buffers inside the zk notebook; elsewhere, and when
  `books.bib` is missing, it notifies and does nothing.
- `:ZkBook { key = "<stem>" }` skips the picker (headless checks).
- Backlinks moved from `<leader>kb` to `<leader>kB` (buffer-local, in
  `ftplugin/markdown.lua`) to free the key.
- Finding a book note later: every zk note picker (`<leader>kn`, `ks`, `kB`,
  `kl`) matches the note's path as well as its title and shows the path
  dimmed, so `bressoud 1989` finds the note titled "Factorization and
  Primality Testing" (`transform` and `format` in `picker_options` in
  `plugins/zk.lua`).
- Following a note link (`<CR>` or `<leader>xo`, `util/links.lua`) opens the
  file with `:edit`, so the cursor returns to where it was last left; LSP
  go-to-definition always lands on line 1 and is now used only for links
  that are not a local `.md` file or that carry a `#anchor`. A book note
  with no remembered position opens on its last line, the `## summary`
  heading.
- New notes from `<leader>ki` open with the cursor on the last line; the
  daily note stays at the top.
- Template and notebook side: `config/zk/CLAUDE.md` § Book notes.

## Essays (`<leader>e`)

Posts for shamindras.com. Logic in `util/essays.lua`, keymaps in
`plugins/essays.lua` (virtual lazy spec depending on snacks). Every action
goes through `~/.config/bin/site-post`, the single source of truth for
where the site lives (`config/bin/CLAUDE.md`). Shell twin: zsh `es`; the
sesh `blog` session (alias `bb`) runs the preview in its preview window.

| Key          | Action                                                            |
| ------------ | ----------------------------------------------------------------- |
| `<leader>en` | New post: template picker, then `site-post new` in a split        |
| `<leader>eo` | Open a post: Snacks picker, posts on the go first                 |
| `<leader>ep` | Open the current post on the running preview                      |
| `<leader>ec` | Prose check (`site-post prose`) in a split                        |

`ep` reads the URL a running preview writes to `.cache/preview-url` (the
post's worktree first, then the main checkout) and swaps in the post's
`/pst-<short>/` path from its front matter.

## Cross-Tool Integration

| Tool       | Integration                                            |
| ---------- | ------------------------------------------------------ |
| tmux       | smart-splits.nvim: C-hjkl nav, `<leader>wh/j/k/l` resize, zoom-aware |
| aerospace  | Autocmd: reload-config on aerospace.toml save          |
| yazi       | Autocmd: clear-cache on yazi.toml save                 |
| lazygit    | Snacks.lazygit() via `<leader>vg`                      |
| borders    | Autocmd: restart service on bordersrc save             |
| sketchybar | Autocmd: reload on sketchybarrc/colors/items save      |
| zk         | zk-nvim with LSP attach on .md files in notebook       |
| fd/rg      | Custom args in snacks/pickers.lua (exclude .git, submods) |

## Theme Management

Colorschemes are registry-driven. Theme data lives in
`lua/shamindras/util/themes.lua` (single source of truth); plugin specs are
auto-generated by `lua/shamindras/plugins/colorscheme.lua`.

- **Themes**: Eldritch (default), TokyoNight, Catppuccin (mocha/macchiato/latte),
  Cyberdream, Dracula, Nightfox (nightfox/terafox/dayfox), Teide (dark/dimmed/light) — 13 variants
- **Add a theme**: add one entry to `M.themes` + `M.order` in
  `util/themes.lua` (plugin, scheme, setup opts, heading/code palettes,
  `background = 'dark' | 'light'`; `separator_fg` is optional — only set
  it to override the centralized default for this theme)
- **Cycle themes**: `<leader>tc` (persists selection to
  `~/.local/state/nvim/colorscheme_state.txt`)
- **Pick theme**: `<leader>fc` (curated Snacks picker with live preview)
- **Update themes**: `:Lazy update`
- **Lazy-loading**: only the active theme loads at startup; others are
  `lazy = true` until cycled/picked
- **Separator / float-border brightness**: centralized via
  `M.SEPARATOR_DARK_FG` and `M.SEPARATOR_LIGHT_FG` in `util/themes.lua`.
  A `ColorScheme` autocmd in `core/autocmds.lua` applies the resolved fg
  to `WinSeparator` and `FloatBorder`. Resolution precedence:
  per-theme `separator_fg` (override) → background-based global → `white`
  fallback. Tweak the two module globals to re-tune globally.

## Markdown Setup

Three plugins + formatter, all lazy-loaded on `ft = "markdown"`:

- **markdown.nvim** — editing: inline style toggle, TOC, checkbox, lists, links
- **render-markdown.nvim** — in-buffer rendering with custom config: linkarzu-style
  heading backgrounds/icons, inline checkboxes, code block borders, link icons
- **marksman** — LSP for non-zk markdown (link validation, completions, go-to-def)
- **prettier** — GFM formatter via conform.nvim (config from `.prettierrc.yaml`: `proseWrap: always`, `printWidth: 120`)

### Markdown Keybindings (filetype-local)

| Key                 | Action                                            | Mode    |
| ------------------- | ------------------------------------------------- | ------- |
| `gl{motion}{style}` | Toggle inline style                               | n       |
| `gll{style}`        | Toggle style (line)                               | n       |
| `gl{style}`         | Toggle style (visual)                             | v       |
| `ds{style}`         | Delete inline style                               | n       |
| `cs{from}{to}`      | Change inline style                               | n       |
| `C-b`               | Toggle bold (cursor word)                         | n, v, i |
| `C-t`               | Toggle italic (cursor word)                       | n, v, i |
| `<CR>`              | Follow link                                       | n       |
| `gL`                | Add link                                          | n, v    |
| `<leader>mx`        | Toggle checkbox (dot-repeatable)                  | n, v    |
| `<C-x>`             | Toggle checkbox (dot-repeatable)                  | n       |
| `<leader>mo` / `mO` | List item below / above                           | n       |
| `<leader>mc` / `mC` | Insert TOC / TOC loclist                          | n       |
| `<leader>tr`        | Toggle render-markdown                            | n       |
| `<leader>mh`        | Promote heading level (dot-repeatable)            | n       |
| `<leader>ml`        | Demote heading level (dot-repeatable)             | n       |
| `<leader>mj`        | Move section down (dot-repeatable)                | n       |
| `<leader>mk`        | Move section up (dot-repeatable)                  | n       |
| `zv`                | Toggle heading fold / focus nearest               | n       |
| `zj`                | Next heading fold (cycle)                         | n       |
| `zk`                | Previous heading fold (cycle)                     | n       |
| `]]` / `[[`         | Next / prev heading                               | n       |
| `]h` / `[h`         | Current / parent heading                          | n       |
| `dah` / `vah`       | Delete/select heading section (heading + content) | n, v    |
| `dih` / `vih`       | Delete/select section content (without heading)   | n, v    |

Style keys: `b`=bold, `i`=italic, `s`=strikethrough, `c`=code span

### LSP Keybindings

| Key          | Action                        | Mnemonic                  |
| ------------ | ----------------------------- | ------------------------- |
| `<leader>cd` | Go to Definition              | [c]ode [d]efinition       |
| `<leader>cr` | Go to References              | [c]ode [r]eferences       |
| `<leader>ci` | Go to Implementation          | [c]ode [i]mplementation   |
| `<leader>ca` | Code Actions                  | [c]ode [a]ctions          |
| `<leader>cn` | Rename Symbol                 | [c]ode re[n]ame           |
| `<leader>ct` | Type Definition               | [c]ode [t]ype             |
| `<leader>cs` | Signature Help                | [c]ode [s]ignature        |
| `<leader>ce` | Diagnostic float at cursor    | [c]ode [e]rror/diagnostic |
| `<leader>cl` | Trigger lint on current file  | [c]ode [l]int             |
| `<leader>co` | Document symbols (Snacks)     | [c]ode [o]utline          |
| `<leader>cS` | Workspace symbols (Snacks)    | [c]ode workspace [S]ymbols|
| `<leader>cf` | Format buffer (conform.nvim)  | [c]ode [f]ormat           |
| `<leader>ti` | Toggle inlay hints            | [t]oggle [i]nlay hints    |
| `K`          | Hover Documentation           | Standard Vim              |

### LSP Routing

- Files inside `$ZK_NOTEBOOK_DIR` → zk LSP (auto-attach via zk-nvim)
- All other `.md` files → marksman (guard in `lspconfig.lua` `root_dir`)
- `$ZK_NOTEBOOK_DIR` is resolved with `vim.uv.fs_realpath` before use (in
  `zk.lua` and the marksman guard): zk canonicalises the notebook root through
  the `~/Dropbox` symlink but not the `dir` sent to `zk.new`, so an unresolved
  path is rejected as "outside the notebook"

### Buffer Settings (ftplugin/markdown.lua)

- Spell check auto-enabled (en_AU/en_GB)
- Treesitter-based heading folding as the initial state; auto-collapse on load
  and every `zv`/`zj`/`zk` rebuild manual folds from the headings, and
  `foldmethod` then stays `manual` so the focused view survives edits (a newly
  typed heading gets its fold on the next `zv`/`zj`/`zk`)
- Section text object `h` via mini.ai + custom treesitter query
  (`after/queries/markdown/textobjects.scm`)
- Theme-aware heading + code block highlights — palettes imported from
  `util/themes.lua` for all 12 themes; auto-updates on `ColorScheme` event
- Buffer-local `zv`/`zj`/`zk` fold cycling — uses treesitter `atx_heading`
  query to cycle all heading levels (overrides global fold-cycling keymaps)
- Hipatterns keywords (TODO, FIXME, etc.) highlighted in all text by default
  (`vim.g.hipatterns_comment_only = false`); toggle with `<leader>th` to
  restrict to comments only. Todo comments picker in `pickers.lua` always
  filters to comment-prefixed lines via rg pattern regardless of this setting.

### Formatter Config (repo root)

- `.prettierrc.yaml` — prettier options (`printWidth: 120`, `proseWrap: always`)
- `.prettierignore` — ignore all except `.md` files (with `!*/` to traverse subdirs)

Both prettier and the markdownlint wiring in `nvim-lint.lua` search upward
from the buffer, so a `.md` file with no config above it formats with
prettier defaults (`proseWrap: preserve`, width 80) and lints with stock
rules. The notes tree (`$NOTES_DIR`: zk + scratch) gets the same
120-column conventions from configs deployed by
`scripts/ops/sync-notes-config` — see `config/zk/CLAUDE.md` § Markdown
formatting config.

### LSP API

Servers use the nvim 0.11+ native `vim.lsp.config()` + `vim.lsp.enable()` API.
LSP capabilities provided by `require('blink.cmp').get_lsp_capabilities()`.

**Configured servers** (`servers` table in `lspconfig.lua`):
- `lua_ls` — Lua, with lazydev for nvim runtime
- `marksman` — markdown (non-zk files; root_dir guards against `$ZK_NOTEBOOK_DIR`)
- `ty` — Python type checker (Astral, pre-1.0). Cmd resolved local-first
  via `util/project_local_resolver.lua`: `<project>/.venv/bin/ty` if present, else
  Mason's ty. Resolved at session start against cwd; recovery for files
  opened from outside their project is `:LspRestart` after cd-ing in.

### Tool installation: single source of truth

`mason-tool-installer` is set up **once** in `lspconfig.lua` with a unified
`ensure_installed` list covering every nvim-managed tool — LSP servers,
linters, AND formatters. nvim-lint and conform contain only their wiring;
they do not own install responsibility.

Ownership (decision `adr-16-formatters-mason`): **Mason installs every
formatter and linter nvim uses**; Homebrew keeps a copy only where a repo
script, just recipe or CI job calls the tool. Two copies therefore exist
for prettier (`just prettier_md`), shellcheck (`just test_static`), stylua
(`just stylua_config`) and the general CLIs jq and yq (scripts, shell use).
jsonlint, shfmt, taplo, yamllint, markdownlint-cli2, ruff, selene and
cmakelint come from Mason only. nvim resolves via Mason's automatic PATH
prepend (mason.nvim default `PATH = "prepend"`); the shell resolves via brew.

**Local-first tool resolution** for `ruff` and `ty`: project's
`.venv/bin/<tool>` if present, else Mason's binary, else PATH. Single
source of truth for the registry lives in
`lua/shamindras/util/project_local_resolver.lua`. Add a new local-first
tool with one row in `local_first_tools`, a new language with one row in
`language_profiles`. Tools without a project-local install pattern (e.g.
marksman, lua_ls, stylua) do **not** belong here — they resolve via
Mason's PATH prepend automatically.

**Lazy-load gotcha (resolved)**: `mason-tool-installer`'s `plugin/` file
registers a `VimEnter` autocmd to call `run_on_start()`. When the plugin
is lazy-loaded after `BufReadPre`, `VimEnter` has already fired and the
autocmd never runs. `lspconfig.lua` calls
`require('mason-tool-installer').run_on_start()` directly after `setup()`
to make missing-tool installs deterministic on first buffer open.

### Diagnostic display

Configured via `vim.diagnostic.config()` in `lspconfig.lua`:
- Nerd-font icons for sign column (`󰅚 󰀪 󰋽 󰌶`)
- `severity_sort = true`, `update_in_insert = false`
- Underline only for WARN+
- Inline `virtual_text` everywhere (`source = 'if_many'`); full
  multiline `virtual_lines` on the **current line only** (nvim 0.11+
  `current_line` mode) — best of both worlds for verbose ty errors.
- Rounded float border with source attribution.

## Completion

Completion is powered by **blink.cmp** (replaced nvim-cmp):

- **Keymap preset**: `default` — `<C-y>` accept, `<C-n>`/`<C-p>` navigate
- **Sources**: lsp, path, snippets, buffer (+ lazydev for lua files)
- **Snippets**: LuaSnip integration via `snippets = { preset = 'luasnip' }`
- **Signature help**: enabled
- **Fuzzy**: Lua implementation
- **Cmdline mode**: enabled with auto-show for `:` commands only (not `/` `?`
  search). Inherits insert-mode keymap preset (`C-n`/`C-p` navigate, `C-y`
  accept). Sources: buffer + cmdline (vim's `getcompletion()` — covers
  commands, options, lua API, file paths). Ghost text enabled for inline
  previews.

## Plugin Consolidation

**mini.nvim**: single `'nvim-mini/mini.nvim'` spec with `event = 'VeryLazy'`.
All 13 modules configured in one `config` function, organized by fold sections:
Text Editing (ai, operators, surround, move, pairs), General Workflow
(bracketed, files), Appearance (icons, statusline, notify, cursorword, hipatterns),
Keymap Discovery (clue).

**snacks.nvim**: single spec with `lazy = false`, `priority = 1000` per
official docs. Module configs in `opts`, all keymaps in `keys` array.
`pickers.lua` is a utility module providing layout config, wrapper functions,
and custom pickers (todo comments, colorscheme, buffers) — no `setup_keymaps()`.

## Development Notes

- **Window resize/swap convention** (smart-splits.nvim): lowercase
  `<leader>wh/j/k/l` = resize (tmux-aware), uppercase `<leader>wH/J/K/L` =
  swap. `<leader>wz` = split horizontal (freed `wh` for resize).
- **options.lua API convention**: use `o` (`vim.o`) for scalar options, `opt`
  (`vim.opt`) only for table-valued assignments (`listchars`, `fillchars`) or
  `:append()`/`:remove()` methods, and `vim.g` directly for global variables
- **Timing chain**: `ttimeoutlen=5` (key code sequences) + tmux `escape-time 0`
  + Ghostty atomic key codes = instant Esc-to-Normal. Do not increase
  `ttimeoutlen` above ~10ms or Esc will feel laggy.
- **Commenting**: built-in `gc`/`gcc` (Neovim 0.10+), no plugin needed
- **Spell corrections**: `]S` / `[S` jump to next/prev misspell and auto-apply
  the first suggestion (compound for `]s1z=` / `[s1z=`). Native `1z=`, `z=`,
  `zg`, `zw`, `]s`, `[s` remain primary; deliberately no `<leader>z*` namespace
  to avoid shadowing vim's heavily-loaded `z` operator menu (folds, scroll,
  spell). Toggle spell on/off with `<leader>ts`.
- **Spell dictionary location**: `vim.o.spellfile` is pinned to
  `stdpath('config') .. '/spell/en.utf-8.add'` (in `options.lua`), which
  resolves through the `~/.config/nvim` → repo symlink to
  `config/nvim/spell/en.utf-8.add`. This makes `zg`/`zw` writes
  reproducible across machines (tracked in git). Default nvim behavior
  would auto-pick `stdpath('data')/site/spell/...` — untracked and
  per-machine. If `:set spell?` ever shows the data-dir path again,
  check that `options.lua` was sourced.
- **LSP progress**: mini.notify built-in `lsp_progress` (no fidget.nvim)
- **Cursor word highlight**: two-tier system — LSP `documentHighlightProvider`
  (semantic, per-buffer) with mini.cursorword (lexical) as universal fallback.
  LSP-capable buffers disable mini.cursorword via `vim.b.minicursorword_disable`.
  Shared toggle: `<leader>tw` sets `vim.g.cursor_highlight_disable` (checked by
  both systems). LspDetach re-enables mini.cursorword for the buffer.
- **Marker fold system**: centralized in `autocmds.lua` via `marker_fold_filetypes`
  whitelist (`javascript`, `julia`, `lua`, `python`, `toml`, `vim`). A `FileType`
  autocmd enforces `foldmethod=marker` (overrides Neovim 0.12 defaults), then
  registers a buffer-local `BufWinEnter` (100ms defer) that collapses all folds
  and opens the one containing the cursor. Guarded by `vim.b.large_file`. Markdown
  is excluded (uses `foldmethod=expr` in `ftplugin/markdown.lua`). To add a
  filetype, append it to the `marker_fold_filetypes` table — no other changes
  needed. Global `zv`/`zj`/`zk` fold cycling in `keymaps.lua` handles ongoing
  navigation (foldmethod-agnostic).
- Format on save via conform.nvim (skips files >100KB)
- Lint debounce: 100ms on BufWritePost/InsertLeave
- Reload config: `:source $MYVIMRC` or `<leader>xb` (source current file)
- Check LSP: `:LspInfo` — check Mason: `:Mason`
- Profile startup: `:Lazy profile` (~24ms startup, 10/29 plugins loaded at start)
- View keymaps: `<leader>sk`
- **Treesitter incremental selection**: uses nvim 0.12 built-in
  `vim.treesitter._select` API (not the plugin's `incremental_selection`
  module). `<A-o>` expands to parent node (outer), `<A-i>` shrinks to
  child node (inner). Works in n/x/o modes, count-aware (e.g., `3<A-o>`).
  Falls back to `vim.lsp.buf.selection_range()` for buffers without a
  treesitter parser. Keymaps defined in `core/keymaps.lua`. Triggered via
  Cmd+Alt+o/i in WezTerm (AeroSpace intercepts bare Alt+letter).
- **Alt key convention**: keymaps use `<A-...>` (not `<M-...>`) to
  explicitly bind to the physical Alt/Option key, since `<M-...>` (Meta)
  can be remapped. In WezTerm, press Cmd+Alt+letter to trigger `<A-...>`
  bindings (bare Alt is intercepted by AeroSpace for workspace switching).
- **Treesitter parsers**: nvim 0.11+ bundles parsers for c, lua, markdown,
  markdown_inline, query, vim, vimdoc. `ensure_installed` lists only
  non-bundled parsers (bash, python, etc.). `auto_install` is disabled and
  `build = ':TSUpdate'` is removed to prevent races when multiple nvim
  instances start simultaneously (e.g., `sesh-reset --common`). Parsers are
  managed by `scripts/ops/setup-nvim-treesitter` (run during `./install` and via
  justfile). Requires `tree-sitter-cli` (`brew install tree-sitter-cli`) for
  compilation. Compiled `.so` files live in
  `~/.local/share/nvim/site/parser/`, revision tracking in
  `~/.local/share/nvim/site/parser-info/<lang>.revision`.
  - **Default mode**: `./scripts/ops/setup-nvim-treesitter` — installs missing
    parsers and updates outdated ones (compares installed vs wanted revision),
    each in one headless nvim using the synchronous `install(...):wait()` /
    `update(...):wait()` API, so it ends as soon as the work is done. On a
    fresh machine it first installs the plugins with one headless start;
    if nvim-treesitter still cannot load it skips with the reason
  - **First start pins lazy.nvim**: `core/lazy-bootstrap.lua` clones lazy.nvim
    (stable tag) and then checks out the commit in `lazy-lock.json`, so the
    first start on a new machine does not rewrite the tracked lockfile
  - **Status mode**: `./scripts/ops/setup-nvim-treesitter --status` — read-only
    table showing parser status, revisions, file sizes, modified dates
  - **Justfile**: `just treesitter_update` (install+update, then status),
    `just treesitter_status` (status only)
  - **Add a parser**: add to `ensure_installed` in `treesitter.lua`, then
    `just treesitter_update`
  - **Manual testing**: `:InspectTree` (AST), `:Inspect` (highlight groups),
    `:checkhealth nvim-treesitter`

## Muscle-Memory Deltas (refactor/nvim-keymap-audit)

Every LHS that changed, was removed, or was renamed in the keymap audit:

| Old LHS        | New LHS        | Action  | Notes                                |
| -------------- | -------------- | ------- | ------------------------------------ |
| `<leader>fr`   | `<leader>br`   | Renamed | File rename → buffer prefix          |
| `<leader>fx`   | `<leader>bx`   | Renamed | File chmod → buffer prefix           |
| `<leader>bf`   | `<leader>cf`   | Renamed | Format → code prefix                 |
| `<leader>na`   | `<leader>xa`   | Renamed | Number add → execute prefix          |
| `<leader>nx`   | `<leader>xx`   | Renamed | Number decrement → execute prefix    |
| `<leader>tn`   | `<leader>tl`   | Renamed | Toggle line numbers                  |
| `<leader>cI`   | `<leader>ti`   | Renamed | Inlay hints → toggle prefix          |
| `<leader>mr`   | `<leader>tr`   | Renamed | Render-markdown → toggle prefix      |
| `<leader>gx`   | `<leader>xo`   | Renamed | Open URL → execute prefix            |
| `<leader>fm`   | `<leader>fa`   | Renamed | Mini.files smart open (nicer to type)|
| `<leader>lg`   | `<leader>vg`   | Renamed | Lazygit → version control prefix     |
| `<leader>pc`   | `<leader>fc`   | Renamed | Pick colorscheme → find prefix       |
| `<leader>k/`   | `<leader>kg`   | Renamed | Kasten grep (no non-alpha depth-2)   |
| `<leader>kb`   | `<leader>kB`   | Renamed | Kasten backlinks (kb is now book)    |
| `<leader>,`    | `<leader>fb`   | Removed | Use `<leader>fb` (already existed)   |
| `<leader>/`    | `<leader>sg`   | Removed | Use `<leader>sg` (already existed)   |
| `<leader>:`    | `<leader>sc`   | Removed | Command history → search prefix      |
| `<leader>fe`   | `<leader>fa`   | Removed | Snacks explorer deleted (use mini.files) |
| `<leader>ll`   | `:Lazy`        | Removed | Lazy menu (depth-1 violation)        |
| `<leader>lu`   | `:Lazy update` | Removed | Lazy update (prefix deleted)         |
| `<leader>lp`   | `:Lazy profile`| Removed | Lazy profile (prefix deleted)        |
| `<leader>ls`   | `:Lazy sync`   | Removed | Lazy sync (prefix deleted)           |
| N/A            | `<leader>bp`   | New     | Copy file path to clipboard          |
| N/A            | `<leader>bn`   | New     | Copy file name to clipboard          |
| N/A            | `<leader>bs`   | New     | Copy file stem to clipboard          |
| N/A            | `<leader>sc`   | New     | Search command history               |
| N/A            | `<leader>kb`   | New     | Kasten book: pick, create, link      |
| `<leader>sr`   | `<leader>sr`   | Changed | Added v-mode (visual selection)      |
| `<leader>fa`   | `<leader>fa`   | Changed | Was active-file; now smart open      |
