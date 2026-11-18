# Progress — `flk_check_*`: report missing views, duplicates and unreadable files (#5)

## Session 2026-11-17

- Plan-mode exploration — phases approved by user (row shape and crate question answered at the gate)
- Created branch `5-flk-check-report-missing-views-duplicate` off origin/main (7755210)
- Scaffolded PWF baseline from issue #5 with approved phases
- Next: start Phase 1
- Phase 1: `R/check.R` (the shared shape: `flk_proto_checks()`, `check_rows()`, `check_order()`, `check_need()`) and `flk_check_read()`; 27 expectations green
- Phase 2: `flk_check_duplicates()`; plan review folded in (findings.md, "Plan review"); fpr's dedupe measured on the test cases
- Phase 3: `flk_check_views()` with `no_view`, paths across sites, stray-link error and the `rbind()` test; a helper bug (temp copy removed when the helper returned) fixed in the test file
- Mutation checks: 10 guards, 9 red at first; the survivor's test added (findings.md)
- Phase 4 text: NEWS, README check example (output from a run, compared with /usr/bin/diff -b), boundary.md fpr rows, CLAUDE.md context bullet
- Checks: check_pkgdown clean; lints 0 on main, 0 on the branch after fixes (reinstalled first); devtools::check 0/0/0; 346 expectations, 0 failed, 0 skipped (ExifTool present)
- Code-check round 1: 2 findings, both fixed (same_file by device and inode; views test reaches the de-duplication)
- Code-check round 2: 2 findings inside round 1's fix, both fixed; enumeration of every file count in the family (findings.md) found one wording fix in flk_check_read()
- Code-check round 3: 2 findings inside the earlier fixes, both fixed; round 2's drop rule reversed; README example fixed; enumeration 2 (findings.md)
- Code-check round 4: 3 findings; blank values fixed (check_text); the file-system read in flk_check_duplicates() put to the owner as a design fork
- Owner chose rows only for duplicates; disk read removed, same_file -> same_path, #11 filed for links in the index
- Code-check round 5: 3 findings + 1 noted, all fixed; loop ended on enumeration 3; 375 expectations, 0 lints
