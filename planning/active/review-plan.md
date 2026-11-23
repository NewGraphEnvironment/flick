# Plan review for #21 (Plan agent, 2026-11-23, tree at 41810ed)
Blockers raised: 4
Owner forks: 2

Each finding was probed before it was folded; B1, B2 and A1 were reproduced directly
(the release skill's never-released branch cuts no tag; every data-raw hit is "camera-trap
media"; the R&D-claim conventions heading is in `CLAUDE.md`'s history).

## Blockers (all folded)
- B1 the merge skill cuts no tag for a never-released dev version: bump to 0.1.0 in the branch.
- B2 the data-raw and research hits are the role key "camera-trap media": not touched.
- B3 below-marker text is generated: checked with the render checker, fixed at its source.
- B4 the plan's own files named private repos: rewritten public-safe.

## Assumptions, ordering, gaps, scope, acceptance (folded)
- A1 history holds every internal `CLAUDE.md`, three hosts and a home path: Open decision 1 rewritten, (b) recommended.
- A2 the issue puts `--public-clean` before the flip: Open decision 2.
- A3 no README.Rmd: chunks run by hand. A4 deploy starts at merge, never dispatched from the branch.
- A5 counts corrected (camera-trap false positives, 5 archives with paths).
- O1 history rewrite happens after merge and before the tag. O2 owner's order: revisions, `--public-clean`, flip.
- O3 pkgdown.yaml comment moved to Phase 1; the `CLAUDE.md` pkgdown bullet written once.
- G1 commit `.claude/visibility` with `CLAUDE.md`. G2 keep the R&D tracking line. G3 the coordinator's claim comments carry a host: re-scan before the flip.
- G4 use the shared scanners. G5 rewrite changed lines whole, fixed wordings. G6 rebuild after merging main.
- G7 Pages needs a POST and a homepage. G8 branch text public-safe. G9 NEWS true at release. G10 drop sentences that become false.
- S1 README gets Ecosystem and Data-and-methods sections. AC1 build from `git archive` without `CLAUDE.md`.

## Declined
- Release version and README scope as owner forks: the issue asks for a tagged release and a
  stranger's README; the version and the convention's section order are mechanism.

## Files the plan names
planning/active/task_plan.md
planning/active/findings.md
planning/active/progress.md
CLAUDE.md
.claude/visibility
.Rbuildignore
README.md
NEWS.md
DESCRIPTION
_pkgdown.yml
.github/workflows/pkgdown.yaml
tests/testthat/test-flick-package.R
dev/dev.R
planning/archive/
