# VS Code Configuration

- **Docs**: https://code.visualstudio.com/docs
- **Installed version**: 1.151.0 (`visual-studio-code` cask, home only)

## File Structure

| File               | Purpose                          |
| ------------------ | -------------------------------- |
| `settings.json`    | Editor and extension settings    |
| `keybindings.json` | Custom keyboard shortcuts        |

## Key Settings

- **Sidebar**: right position
- **Activity bar**: hidden
- **External terminal**: Alacritty
- **Font size**: 14, ligatures enabled
- **Vim plugin**: heavily customized keybindings (g+p for peek definition)
- **File exclusions**: .git, .svn, .DS_Store
- **Telemetry**: `telemetry.telemetryLevel` is `off`, and `redhat.telemetry.enabled` is false

## Development Notes

- The R editor: the `vscode` unit in `manifest.json` installs the R
  (`REditorSupport.r`) and Quarto (`quarto.quarto`) extensions; see `config/r/CLAUDE.md`
- Assigned to workspace S in **aerospace**
- Launched/quit via the **Hammerspoon leader**
