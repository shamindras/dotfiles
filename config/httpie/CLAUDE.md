# HTTPie Configuration

- **Docs**: <https://httpie.io/docs/cli/config>
- **Installed version**: not recorded yet; the keys below were checked against the HTTPie source (`master`, 2026-11-29)

## File Structure

| File          | Purpose                             |
| ------------- | ----------------------------------- |
| `config.json` | HTTPie defaults, linked as one file |

## Key Settings

- `disable_update_warnings: true`: HTTPie does not contact packages.httpie.io to look for a newer version
- `default_options: []`: no default flags

## Development Notes

- Only `config.json` is linked (`~/.config/httpie/config.json`). The folder itself stays a real folder, because
  HTTPie writes its sessions and `version_info.json` there
