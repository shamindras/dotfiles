# zk Configuration

- **Docs**: https://github.com/zk-org/zk
- **Installed version**: zk 0.15.7 (verified 2026-12-26)

## File Structure

| File          | Purpose                                                              |
| ------------- | -------------------------------------------------------------------- |
| `config.toml` | Notebook config (groups, aliases, LSP)                               |
| `templates/`  | Note templates (daily.md, idea.md, book.md)                          |
| `notebook/`   | Canonical prettier + markdownlint configs for `$NOTES_DIR`   |

## Key Settings

- **Notebook dir**: `$NOTES_DIR/zk` (`config.toml` `dir`; zk expands env vars there, and `ZK_NOTEBOOK_DIR` takes precedence). `NOTES_DIR` is `~/Dropbox/notes` at home, `~/notes` at work
- **Filename**: `{{slug title}}-{{id}}` with 5-char alphanum IDs (journal: the date; books: the stem, no ID)
- **Groups**: journal (daily auto-numbered), ideas (with template), books (one note per cited book)
- **Aliases**: daily, edit (interactive), list, search
- **Editor**: nvim, pager: less, fzf-preview: bat
- **LSP**: wiki-title link hints, dead-link errors

## Notebook layout (`$NOTES_DIR/zk/`)

| Path                  | Synced? | Notes                                                              |
| --------------------- | ------- | ------------------------------------------------------------------ |
| `journal/`, `ideas/`, `books/` | Yes | Markdown notes — canonical source of truth, cross-machine via Dropbox. |
| `.zk/`                | **No**  | `setup-zk` sets `com.apple.fileprovider.ignore#P=1` and `com.dropbox.ignored=1` (home only). Local-only, regenerable. |
| `.zk/notebook.db`     | **No**  | SQLite index, rebuilt lazily by zk-nvim LSP from the markdown files.   |
| `.zk/notebook.db-wal`, `.zk/notebook.db-shm` | **No** | Transient SQLite WAL sidecars (long-lived during nvim sessions).       |
| `.zk/templates/`      | **No**  | Cache rsync'd locally from `config/zk/templates/` by `sync_templates()` in `config/nvim/lua/shamindras/plugins/zk.lua`. |

## Book notes (`books/`)

One note per cited book, created on demand, never in bulk. The filename is the
booklib stem, so the note, the `books.bib` key and the PDF share one string
(`bressoud-1989-factorization-and-primality-testing`); search that stem in
Raycast to open the PDF.

- **Create and link**: `<leader>kb` in nvim, from a note inside the notebook.
  A Snacks picker lists `$DROPBOX_BOOKS_DIR/books.bib` (read in place, never
  copied); Enter creates the note when it is missing and inserts
  `[Bressoud (1989)](../books/<stem>)` at the cursor without leaving the
  current note. Follow the link with `<CR>`.
- **Template** (`book.md`): frontmatter (`date`, `title`, `book_author`,
  `year`, `citekey`, `tags: [book]`), an H1, a byline and `## summary`.
  - `title` and the H1 lead with the author so the note is found by author:
    `Bressoud (1989): Factorization and Primality Testing` (the link label,
    then the bib title in smart title case).
  - The byline names everyone: `_Marco Bittelli, Roberto Olmi and Rodolfo
    Rosa. Springer, 2022._`; `book_author` holds the same people,
    `; `-separated (not `author`, which would read as who wrote the note).
  - zk is passed the stem as its title, and the human fields through `extra`
    (`display_title` and `book_author` YAML-escaped; `heading` and `byline` raw).
- **Template cache**: `<leader>kb` re-syncs `.zk/templates/` whenever the
  cached `book.md` is missing or differs from `config/zk/templates/book.md`,
  so a template edit takes effect on the next new book note.
- **Directory**: `zk new` fails on a missing directory, so `setup-zk` and the
  nvim command both create `books/`.
- **Without the library** (work profile): `<leader>kb` reports that
  `books.bib` was not found.

## Markdown formatting config (`$NOTES_DIR/`)

prettier (conform.nvim) and markdownlint-cli2 (nvim-lint) both search upward
from the file being edited, so one config set at the notes root serves the zk
notebook and the scratch directory (`notes/scratch`, a sibling of `zk/`).
`config/zk/notebook/` mirrors the notes tree and is the source of truth;
`scripts/ops/sync-notes-config` copies it out (never symlinks — Dropbox does
not sync symlinks reliably).

| Deployed path                      | Source (`config/zk/notebook/`) | Notes                                            |
| ---------------------------------- | ------------------------------ | ------------------------------------------------ |
| `notes/.prettierrc.yaml`           | `.prettierrc.yaml`             | `printWidth: 120`, `proseWrap: always`           |
| `notes/.prettierignore`            | `.prettierignore`              | Markdown only; skips `.zk/`, `.claude/`          |
| `notes/.markdownlint-cli2.yaml`    | `.markdownlint-cli2.yaml`      | MD013 at 120; MD041 on (scratch starts with H1)  |
| `notes/zk/.markdownlint-cli2.yaml` | `zk/.markdownlint-cli2.yaml`   | Override: MD041 off, frontmatter title not an H1 |

Refresh after editing a tracked copy: `just notes_config_sync` (also part of
`just sync-all`). `./install` runs it via `setup-zk`. Dropbox syncs the
deployed copies to other machines.

Why `.zk/` is Dropbox-ignored: on macOS Tahoe (26.x), `~/Library/CloudStorage/Dropbox`
is a File Provider that materialises files on demand. A synced `notebook.db`
can be partially-resident while SQLite is mid-write, which corrupts B-tree
pages. Keeping `.zk/` local-only removes the entire race.

## Recovery

- **Rebuild a corrupt or missing index**: `./scripts/setup/setup-zk` from the
  dotfiles repo root. Idempotent — backs up a corrupt `notebook.db` to
  `/tmp/notebook.db.corrupt-<ts>.bak`, removes it, and lets the zk-nvim LSP
  rebuild on next markdown buffer open (~500ms for 200 notes).
- **Re-seed `.zk/templates/` from scratch**: `rm -rf
  $ZK_NOTEBOOK_DIR/.zk/templates && ./scripts/setup/setup-zk`. The starter
  templates from `config/zk/templates/` are copied back in. zk-nvim's
  `sync_templates_with_callback` (triggered by `<leader>kD` / `<leader>kI`)
  also refreshes on demand.

## Development Notes

- Zsh functions `k`/`ki` wrap zk with template sync from config to notebook
- Nvim integration via zk-nvim plugin (`<leader>k` prefix)
- Setup script: `scripts/setup/setup-zk`
- Scratch notes live **outside** the notebook (`$NOTES_DIR/scratch`,
  see `config/nvim/CLAUDE.md` § Scratch Notes). `<leader>np` promotes one into
  `ideas/` via `zk.api.new` (title = H1, `idea.md` template, body appended
  after creation because the template does not render `{{content}}`)
