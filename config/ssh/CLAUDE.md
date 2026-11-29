# SSH Configuration

- **Docs**: https://man.openbsd.org/ssh_config
- **Installed version**: system OpenSSH (macOS built-in)

## File Structure

| File     | Purpose                      |
| -------- | ---------------------------- |
| `config` | Host-specific SSH settings   |

## Key Settings

- **Host**: github.com
- **AddKeysToAgent**: yes (caches key in ssh-agent)
- **IdentityFile**: `~/.ssh/id_ed25519_github` (one key per Mac, from
  `setup-github-auth`), then the pre-overhaul `~/.ssh/id_ed25519` as a marked
  transitional fallback until the auth step has run (N16)
- **IdentitiesOnly**: yes (only these keys are offered to github.com)
- **Work Mac**: the `ssh` unit is off in the work profile, so nothing is
  linked into `~/.ssh` and Homebrew OpenSSH is not installed (Apple's `ssh`
  stays, with its `UseKeychain` support). SSH for the employer's GitHub is set
  up by hand

## Development Notes

- Ed25519 keys preferred over RSA
- Add more Host blocks for additional servers
