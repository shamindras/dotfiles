---
id: adr-23-bootstrap-weekly
type: adr
date: 2026-12-17
status: accepted
supersedes: none
---

# The real bootstrap runs weekly, not on every push

[Layer 3](adr-12-testing.md), a real `./bootstrap` per profile on a clean macOS runner, runs in
`.github/workflows/bootstrap.yml` on Sundays and by hand, not in `ci.yml`. The home run took about 31 minutes, mostly
MacTeX, and every push waited for it. Layers 1 and 2 still run on every push. A scheduled run checks out `main` and
installs whatever `generated/<profile>/Brewfile` lists there that week, so trimming the manifest shortens it. A change
to the install path is tested before merge with `gh workflow run bootstrap.yml --ref <branch>`.
