# Decisions

The knowledge graph for the profile-driven bootstrap: one fact per file. Notes are append-only. To change one, add a new
note whose `supersedes` names the old file; never edit an accepted note. `scripts/test/check-docs` lints the front
matter and links, and `scripts/test/check-invariants` runs each invariant's `verify` command.

| Note                                                                            | Type      | Title                                                          |
| ------------------------------------------------------------------------------- | --------- | -------------------------------------------------------------- |
| [adr-01-repos-dir](adr-01-repos-dir.md)                                         | adr       | Repos live in ~/repos                                          |
| [adr-02-repos-dir-var](adr-02-repos-dir-var.md)                                 | adr       | REPOS_DIR replaces DROPBOX_REPOS_DIR                           |
| [adr-03-no-git-in-dropbox](adr-03-no-git-in-dropbox.md)                         | adr       | No git repos in Dropbox                                        |
| [adr-04-engine](adr-04-engine.md)                                               | adr       | Homebrew, dotbot, manifest                                     |
| [adr-05-work-modules](adr-05-work-modules.md)                                   | adr       | Work modules on day one                                        |
| [adr-06-git-identity-2](adr-06-git-identity-2.md)                               | adr       | Git identity per profile; the work email stays off the repo    |
| [adr-06-git-identity](adr-06-git-identity.md)                                   | adr       | Git identity is untracked (superseded)                         |
| [adr-07-home-github-auth](adr-07-home-github-auth.md)                           | adr       | Home GitHub auth: fresh key per Mac                            |
| [adr-08-work-github-auth](adr-08-work-github-auth.md)                           | adr       | Work GitHub auth: HTTPS pull-only first                        |
| [adr-09-no-brewfile-dump](adr-09-no-brewfile-dump.md)                           | adr       | No Brewfile auto-dump                                          |
| [adr-10-notes-at-work](adr-10-notes-at-work.md)                                 | adr       | Notes at work in ~/notes                                       |
| [adr-11-macos-settings](adr-11-macos-settings.md)                               | adr       | macOS settings per profile                                     |
| [adr-12-testing](adr-12-testing.md)                                             | adr       | Testing in three layers, no VM                                 |
| [adr-13-dead-weight](adr-13-dead-weight.md)                                     | adr       | Delete the dead weight                                         |
| [adr-14-decision-memory](adr-14-decision-memory.md)                             | adr       | Decisions live in docs/decisions                               |
| [adr-15-keeping-fresh-2](adr-15-keeping-fresh-2.md)                             | adr       | Pins move by hand; no weekly update job                        |
| [adr-15-keeping-fresh](adr-15-keeping-fresh.md)                                 | adr       | Weekly update PR and mise scoreboard (superseded)              |
| [adr-16-formatters-mason](adr-16-formatters-mason.md)                           | adr       | Mason owns the formatters and linters nvim uses                |
| [adr-17-no-recovery-guide](adr-17-no-recovery-guide.md)                         | adr       | No recovery guide in the repo                                  |
| [adr-18-signing-per-profile](adr-18-signing-per-profile.md)                     | adr       | Commit signing is a profile setting                            |
| [adr-19-credential-helper-per-profile](adr-19-credential-helper-per-profile.md) | adr       | gh as git's credential helper is a profile setting             |
| [adr-20-work-open-source-review](adr-20-work-open-source-review.md)             | adr       | Work packages pass Xero's open source checks                   |
| [adr-21-surfingkeys-per-profile](adr-21-surfingkeys-per-profile.md)             | adr       | Surfingkeys config is rendered per profile                     |
| [adr-22-ci-skips-upstream-breaks-2](adr-22-ci-skips-upstream-breaks-2.md)       | adr       | CI leaves out a package that upstream has broken               |
| [adr-22-ci-skips-upstream-breaks](adr-22-ci-skips-upstream-breaks.md)           | adr       | CI leaves out a package that upstream has broken (superseded)  |
| [adr-23-bootstrap-weekly-2](adr-23-bootstrap-weekly-2.md)                       | adr       | The real bootstrap runs on demand, not on a schedule           |
| [adr-23-bootstrap-weekly](adr-23-bootstrap-weekly.md)                           | adr       | The real bootstrap runs weekly, not on every push (superseded) |
| [adr-24-local-hooks](adr-24-local-hooks.md)                                     | adr       | Layers 1 and 2 run in local git hooks, not on macOS runners    |
| [adr-25-work-bare-essentials](adr-25-work-bare-essentials.md)                   | adr       | The work Mac installs only what a config or a daily habit uses |
| [inv-bootstrap-no-dropbox](inv-bootstrap-no-dropbox.md)                         | invariant | Bootstrap needs no Dropbox                                     |
| [inv-bootstrap-no-ssh-key](inv-bootstrap-no-ssh-key.md)                         | invariant | Bootstrap needs no SSH key                                     |
| [inv-generated-matches-manifest](inv-generated-matches-manifest.md)             | invariant | Generated files match the manifest                             |
| [inv-home-parity-2](inv-home-parity-2.md)                                       | invariant | Rendered home equals today's install                           |
| [inv-home-parity](inv-home-parity.md)                                           | invariant | Rendered home equals today's install (superseded)              |
| [inv-no-link-into-cloudstorage](inv-no-link-into-cloudstorage.md)               | invariant | No link resolves into CloudStorage                             |
| [inv-no-profile-branches](inv-no-profile-branches.md)                           | invariant | No file branches on the profile name                           |
| [inv-off-unit-leaves-nothing-2](inv-off-unit-leaves-nothing-2.md)               | invariant | An off unit leaves nothing behind                              |
| [inv-off-unit-leaves-nothing](inv-off-unit-leaves-nothing.md)                   | invariant | An off unit leaves nothing behind (superseded)                 |
| [pattern-ratchet-loop](pattern-ratchet-loop.md)                                 | pattern   | Ratchet loop per node                                          |
| [pattern-values-not-branches](pattern-values-not-branches.md)                   | pattern   | Values, not branches                                           |
| [vocab-expected-fail](vocab-expected-fail.md)                                   | vocab     | Expected failure (XFAIL)                                       |
