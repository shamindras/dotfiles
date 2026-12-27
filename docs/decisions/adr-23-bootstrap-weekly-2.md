---
id: adr-23-bootstrap-weekly-2
type: adr
date: 2026-12-27
status: accepted
supersedes: adr-23-bootstrap-weekly
---

# The real bootstrap runs on demand, not on a schedule

[Layer 3](adr-12-testing.md), a real `./bootstrap` per profile on a clean macOS runner, runs only when started with
`gh workflow run bootstrap.yml --ref <branch>`: before merging a change to the install path and before setting up a new
Mac. The Sunday schedule is gone. Of its first four runs, two lost jobs because GitHub had no macOS arm64 runner to give
them ("not acquired by Runner" after 15 minutes), and each loss mailed a failure about GitHub's capacity, not this repo.
The schedule also fired about seven hours late. A run installs whatever `generated/<profile>/Brewfile` lists at the
commit it checks out. Replaces [the earlier note](adr-23-bootstrap-weekly.md).
