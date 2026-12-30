# Land Workflow

Executes after commit (step 9) or standalone if no changes to commit.
Requires a feature branch — refuses from `main` (enforced in step 2).

If no changes were committed (clean tree with `--land`), skip steps 3–9
and begin here directly.

## 10a. Pre-flight checks

1. **Uncommitted changes**: `git status --short`. If changes remain,
   warn and ask whether to proceed or stop.
2. **Base branch**: `--land-main` → `main`. `--land` → default `main`.
3. **Fetch**: `git fetch origin <base>`.
<!-- REPO-SPECIFIC: land-divergence -->
4. **Divergence**: `git rev-list --count HEAD..origin/<base>`. New commits
   on base are fine: the merge commit in 10d joins the two histories. Do
   **not** rebase the branch (a pushed branch would then need a force-push).
   Check for conflicts with `git merge-tree --write-tree origin/<base> HEAD`;
   if it exits non-zero, report the conflicting files and **stop**.
<!-- END REPO-SPECIFIC -->
5. **Up-to-date**: if `git diff origin/<base>...HEAD` is empty →
   "nothing to land", **stop**.

## 10b. Push

- `git push -u origin <branch>`.
- If rejected → report and **stop**. Never force-push.

## 10c. Create PR

- Check existing: `gh pr view --json state 2>/dev/null`.
  - Open → reuse, skip creation.
  - Merged/closed → warn and **stop**.
- Create: `gh pr create --base <base> --title "<subject>" --body "<body>"`.
  - Title = commit subject (includes emoji if `--emoji` was active).
  - Body = commit body, or diff stat summary. Multi-commit: list subjects.
- Print PR URL.

## 10d. Merge

<!-- REPO-SPECIFIC: land-merge-strategy -->
- `gh pr merge --merge --delete-branch`.
  - `--merge` lands the branch with a merge commit: split commits keep
    their hashes and the merge commit records the PR number. Never use
    `--rebase` or `--squash`, and never push to the base branch directly.
  - `--delete-branch` removes remote feature branch.
<!-- END REPO-SPECIFIC -->
- **Failure modes** (report and stop):
  - Required reviews → "PR requires review. Open at <URL>."
  - Failing/pending checks → "Checks pending. Open at <URL>."
  - Other → report `gh` output.

## 10e. Local cleanup

<!-- REPO-SPECIFIC: land-cleanup -->
`gh pr merge --merge --delete-branch` (step 10d) normally checks out the
base branch, pulls, and deletes the local feature branch. Confirm it did
rather than assuming:

1. `git status -sb` — must show `<base>...origin/<base>` with nothing ahead
   or behind. If the local pull failed (for example on a dirty tree), run
   `git switch <base> && git pull --ff-only --autostash`, then
   `git branch -d <branch>`.
2. `git log --oneline -3` — confirm the merge commit is at the top.
<!-- END REPO-SPECIFIC -->
3. Print: `"Landed <branch> into <base>: <hash> <subject>"`.

## Step overrides

- **Step 2**: `--land`/`--land-main` on `main` = hard error. Offer to
  create a feature branch and move unpushed commits there. If accepted,
  proceed with land workflow from the new branch.
- **Step 9**: After post-commit, proceed to 10a–10e above.
