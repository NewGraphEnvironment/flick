# Code-check round 3, branch review for #21 (head c7fc0c9)

## Checklist read

Rule headings only (index_code-check.md): "A guard's scope, escape hatches, and remedies" and "A fixture that cannot reach the failure mode" apply to the mechanism below; no other heading applied.

## Mechanism

Rounds 1 and 2 each fixed the lines their own grep matched, so every fix was scoped to the surface that was being scrubbed (archives, then the plan) and left unchecked the text that the review itself and the fix commits write. The shared assumption: the sweep's output (findings files, plans, commit messages) is not a surface the sweep covers. The reach is every tracked file, the planning/active files written on this branch, and this branch's commit messages.

## Findings

## Clean

No real leaks or broken text found at c7fc0c9.

## Enumeration

| Candidate set | Size | How checked | Hits |
|---|---|---|---|
| All tracked files except CLAUDE.md (private repo names, 79 names, whole-word, case-insensitive) | all of `git ls-files` | `git grep -n -iwE` with the live private-repo list | Only common words and role keys: `mm` (EXIF byte order and minutes) in R/exif_time.R, data-raw and one log; "camera-trap" role key in data-raw, research, README, planning. Read each; none is a repo name. |
| Same set, host names, home and local project paths, tailnet/LAN strings | all | `git grep -n -iwE` | One URL path `/users/{o}/repos` in data-raw/dependencies_measure.R (GitHub API, not a path); planning/active/task_plan.md:56 and :87 describe the grep; planning/archive/2026-11-issue-4-index-read-link/review-round1.md:45 holds a generic `/Users/...` with no user name. None is a leak. |
| `name#N`, `#N` above 21, `PR #N` pointing off flick | all | `git grep` for `#N` greater than 21, for each private repo name followed by `#`, and for any prefix other than crate, fs, bag, fpr, flows, ngr | None. Only match is a stray `-#21` in planning/active/review-round2.md:5 (flick's own, in a heading). |
| GitHub URLs naming an org repo | 59 mentions | `git grep -ohiE "NewGraphEnvironment/<name>"` | bag, crate, flick, flows, new_graphiti (checked: public). None private. |
| Branch-written files (`git diff --name-only 41810ed...HEAD`) | 37 files | covered by the whole-tree greps above, plus reading review-round1.md and review-round2.md | review-round1.md and review-round2.md quote no private name, number, path or host; they describe classes. |
| planning/active/*.md (findings, progress, task_plan, review-plan, review-round1, review-round2) | 7 files | same greps, read hits | Only the "camera-trap" role key and grep descriptions. |
| Branch commit messages (`git log --format=%B 41810ed..HEAD`) | all commits | grep for private names, hosts, paths, `name#N`, `PR #N` | None. |
| Personal data: maintainer email and ORCID in DESCRIPTION, CITATION.cff, man/flick-package.Rd | 4 lines | read | The package author's public contact details, intended for a public package; not a private-neighbour leak. |
