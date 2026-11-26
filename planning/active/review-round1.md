# Code-check round 1: flk_sheet_tile() (#8)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped. The other 24 headings were not read.
- code-check-r.md: 13 of 132 headings: "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames", "`tryCatch(warning = )` DISCARDS the value", "`paste()` with a zero-length argument", "`$` on a list partial-matches", "Cross-function consistency for label/string normalization", "A `pkg::` call in a test passes `devtools::test()`", "`local_mocked_bindings`" (no such heading; nothing matched), "Under `R CMD check`, tests run from a temp dir", "`tempfile()` lives in the session tempdir", "`ifelse()` with an all-NA test", "`c()` dispatches on its first argument", "`identical()` on two reader results", "`sort()` and `order()` collate by `LC_COLLATE`". 120 not read.
- code-check-spatial.md: 1 of 98: "A nodata value written to PNG comes back from magick as alpha". 97 not read.
- code-check-shell.md: 0 of 75 (the diff has no shell code). 75 not read.

The index, diff and changed files were read from file. I also read R/derive.R, R/flk_check_views.R, R/check.R, R/organise.R, R/encoding.R, R/sort_bytes.R, `resize_dims()` and the organise harness in R/flk_organise_rename.R.

Verification: test-flk_sheet_tile.R passes (86 expectations, 0 failed or errored) in a detached worktree at b11d99b. The two probes below ran there too. That worktree has been removed, and the repo was not touched.

## Findings

- **[severity: fragile]** R/flk_sheet_tile.R:152-156, 197-209: the image's name takes `project` from `text_native(as.character(links$project))`, not `check_text()`. Every other name part in the package goes through `check_text()` (organise_rename's `value()`; `site` here). This has two results, both measured:
  - A numeric project of 100000 names the image `1e+05_s1.jpg`. This is the misreading `text_number()`'s comment in R/check.R exists to prevent ("a numeric site id would become a folder or a stored id that matches nothing").
  - A blank project (`""`) is not read as missing, so it is not `no_name`, and `name_unsafe("")` is FALSE. With `name = c("project", "site")` the image is `_s1.jpg`. With `name = "project"` it is a hidden file, `.jpg`, reported `written`. The roxygen says `no_name` covers "a column `name` uses is missing for this site".
  - Fix: build the name parts from `check_text()` values. Keep the matching key against `flk_check_views()`'s `checked$project` as it is, which uses the same `as.character()` spelling, or the view-problem lookup at line 177 stops matching.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization"

- **[severity: fragile]** tests/testthat/test-flk_sheet_tile.R:91-102 ("views are checked before names and photos"): the test cannot reach the property it names. Its comment says site_a lacks a view and Site_A "is tried", but both sites have the same two links and `views` adds "road", so both are `view_missing`, as the expectation on line 99 accepts. The documented rule, "A site stopped by its views takes no name, so it clashes with none", is therefore untested.
  - Mutation: in R/flk_sheet_tile.R:210, group over `which(!is.na(target))` and mark only the members whose status is still NA as `name_clash`. A view-stopped site then makes its namesake a clash, and the whole file stays green (86 expectations, 0 failed).
  - The fixture needs site_a to lack a view while Site_A has them all. Site_A should then come back `unreadable`, not `name_clash`.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "Restore the bug and prove the guard fires"

- **[severity: fragile]** README.md:99-101: "A site missing a view, or showing one twice, is reported and gets no image unless a blank panel is asked for." This tells the reader `blank = TRUE` also makes an image for a repeated view. The code always stops a repeated view (R/flk_sheet_tile.R:184-186), and so does the test at test-flk_sheet_tile.R:104-114. NEWS.md says it correctly ("unless a blank panel is asked for a missing view"), so this public sentence contradicts both the function and NEWS.
  - **Rule:** none

No security issues found. The encoding guards, staging, overwrite protection of photos in `x`, the within-call `placed_id` check, the grid layout (both fill orders), the read-back checks and the error containment per site all held on reading, and the tests pass.

index, diff and changed files read from file
