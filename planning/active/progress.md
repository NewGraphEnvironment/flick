# Progress — `flk_organise_*`: rename photos and sort them into folders (#6)

## Session 2026-11-24

- Plan-mode exploration — phases approved by user
- Created branch `6-flk-organise-rename-photos-and-sort-them` off origin/main
- Scaffolded PWF baseline from issue #6 with approved phases
- Next: start Phase 1

## Phase 1, 2026-11-24

- Completed: `flk_organise_visit()` with 15 tests (53 expectations). The plan review
  (`review-6.md`) came back during the phase. Its Phase 1 findings are folded in: no zone is
  refused, POSIXlt is converted, and a clock time passed twice is placed only when both readings
  agree. Its Phase 2 and 3 findings are folded into `task_plan.md`.
- Guards proved by restoring each defect: the closed interval, the two readings agreeing, the
  empty-zone refusal, and the clock round trip each turned one test red.
- Next: Phase 2, `flk_organise_rename()`.

## Phase 2, 2026-11-24

- Completed: `flk_organise_rename()` with 22 tests (74 expectations), the family's result
  shape and helpers in `R/organise.R` (`flk_proto_organise()`, `case_ascii()`,
  `name_unsafe()`). The review's Phase 2 findings are in: lstat of the target and of each folder
  level, copy to a temporary name then rename, case-folded clash key plus an inode check,
  `stem`, column clashes refused, empty folders it made removed.
- The composed/decomposed test ran here, not skipped: this disk takes the two as one name, and
  the inode guard reports the second as `name_clash`.
- Guards proved by restoring each defect (12): extension kept, `present` on a rerun,
  `overwrite`, a directory at the target, the clash group, the case-fold key, the copy checksum,
  a folder that is a link, removing an empty folder, the inode clash, control characters,
  `no_name`. Each turned at least one test red.
- Next: Phase 3, docs.

## Phase 3, 2026-11-24

- Completed: `pkgdown::check_pkgdown()` clean. The README has an `organise` paragraph and the
  Learn more sentence. `research/boundary.md` gains "Organise copies, never moves or deletes",
  names the new functions in the fpr table, and says visit reads rows and rename checks each
  copy. CLAUDE.md's family bullet and boundary line are updated, and so is
  `research/README.md`. The tagline is unchanged.
- Next: validation.
