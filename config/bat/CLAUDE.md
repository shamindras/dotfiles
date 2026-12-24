# bat Configuration

- **Docs**: https://github.com/sharkdp/bat
- **Installed version**: bat 0.27.0 (verified 2026-12-24)

## File Structure

| File     | Purpose                             |
| -------- | ----------------------------------- |
| `config` | Runtime flags (theme, style, pager) |

## Key Settings

- **Theme**: `Catppuccin Mocha` (built-in)
- **Style**: `grid,numbers` (line numbers + grid)
- **Pager**: `less -FRS` with italic support

## Theme Management

bat ships built-in themes — no vendored files needed.

- **List themes**: `bat --list-themes`
- **Set theme**: edit `--theme="<name>"` in `config`
- **No cache**: nothing builds `~/.cache/bat`. A built cache is tied to
  the bat version, so after a bat upgrade every `bat` call fails with
  "binary caches ... are not compatible". Fix: `bat cache --clear` (or
  `brew_rebuild`).
- **Custom themes**: if `.tmTheme` files are ever added under
  `~/.config/bat/themes/`, `bat cache --build` is needed again, after
  every bat upgrade too.

## Development Notes

- Used as pager by **gh**, **fzf** (Ctrl-T preview), and **zk**
