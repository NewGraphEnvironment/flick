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

## Code-check round 1, 2026-11-24

- Six findings, all real, all fixed: a cli plural on a numeric vector lost the visit error's
  class; a numeric site became "1e+05" (`text_number()` now writes numbers in full, through
  `check_text()`, which also fixes `flk_check_views()` and, through `flk_index_link()`'s table
  rule, a defect older than this branch); `overwrite = TRUE` could replace another row's
  source in a reorganisation in place (now refused by device and inode); `same_bytes` was
  given before the first row touched the disk (now each path is tried in turn); a malformed
  clock time was blamed on a clock change; the example's comment described the wrong clash.
- Each new guard turned at least one test red when its defect was put back. Suite 205 tests, 0
  failing; lint 0.

## Code-check round 2, 2026-11-24

- Three findings, all inside round 1's fixes, all fixed: `text_number()` formatted a classed
  double's bits (`bit64::integer64`), so it now formats only plain doubles; a later path of the
  same bytes took the lead's name but its own folders, which on a case-sensitive disk could
  check one folder and write through another, so it now takes the lead's folders too; a clock
  time `strptime` rolls over (24:00:00, a leap second) was blamed on a clock change, so the
  parse must now read back as the text.
- Guards turned red when put back: classed numbers, clock round trip. The lead-folder guard
  cannot go red on this case-insensitive disk (a and A are one folder here). Its test runs
  for real on CI's Linux runners.
- A round found a defect inside a fix, so only an enumeration ends the loop.

## Code-check round 3 and the enumeration, 2026-11-24

- Round 3 named the mechanism: one fact derived twice, an in-memory copy (a folded name, a
  parsed time) decided without checking against the disk or the text. Two places broken, both
  fixed: `present` rows were not recorded by disk identity, so a second run could overwrite a
  copy through a name the file system takes as one (now one record of every placed target, by
  folded name and by device and inode, with its bytes); the clock column was parsed before
  its shape was checked, so one invalid string aborted the call (now matched by bytes first).
- Enumeration (`review-enumeration.md`): 25 places, 0 broken. This ends the loop. Suite 209
  tests, 0 failing; lint 0.
