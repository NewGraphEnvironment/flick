# Code check, round 2: flk_sheet_tile() (#8)

## Checklist read

- code-check-python.md: in full (nothing in the diff is Python).
- code-check-r.md, by heading, 20 read: "`$` on a list partial-matches, ...", "`tryCatch(warning = )` DISCARDS the value ...", "`ifelse()` with an all-NA test ...", "`paste()` with a zero-length argument ...", "`tempfile()` lives in the session tempdir ...", "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames ...", "`c(name = x)` keeps `x`'s own name ...", "`match()` treats NA as a matchable VALUE ...", "`data.frame()` recycles a scalar ...", "Tests that silently do not run", "A `skip_if_not()` skips only its own `test_that()` block", "A `pkg::` call in a test passes `devtools::test()` ...", "Under `R CMD check`, tests run from a temp dir ...", "`tryCatch()` nests its handlers ...", "`normalizePath()` renames through a symlink ...", "A `function(...)` mock hides arguments ...", "`identical()` on two reader results ...", "`sort()` and `order()` collate by `LC_COLLATE` ...", "`chk::chk_whole_number()` passes `Inf` ...", "`as.integer(\"NaN\")` is `0` ...". 112 not read.
- code-check-spatial.md, by heading, 1 read: "A nodata value written to PNG comes back from magick as alpha". 97 not read.
- code-check-shell.md: 0 read (the diff holds no shell); 75 not read.
- code-check.md: the prose of every H3 under `## Mechanisms` (table rows skipped); 0 of the stand-alone headings.

Index, diff and changed files read from file. Also read R/derive.R, R/flk_check_views.R, R/check.R, R/encoding.R, R/organise.R, R/sort_bytes.R, R/flk_organise_rename.R (organise_place, organise_existing, organise_id, organise_copy), R/flk_derive_resize.R (resize_dims), and tests/testthat/helper-photos.R.

Run: test-flk_sheet_tile.R in a detached worktree of 886c2be, NOT_CRAN=true: 17 tests, 0 failed, 0 errors, 0 skipped. Worktree removed.

## Findings

- **[fragile]** tests/testthat/test-flk_sheet_tile.R:87-97 — round 1's rewritten test "a site stopped by its views takes no name, and its photos are not read" cannot reach its second claim. Its unreadable photo (`site_b/truncated.jpg`) is linked to view `road`, which is not in `views`. `sheet_one()` reads only the checksums in `out$sources[[i]]`, and those are built only from `views`, so that photo is never read whatever order the checks run in. Site_a's only shown photo (upstream, IMG_0001) is readable. Mutation, run in the worktree: before the views loop, read each site's shown photos with magick and set `unreadable` on failure, letting that status take precedence over `view_missing`. That is the "photos read before views" defect. The test stayed green. Its name-precedence half still holds: moving the name clash ahead of the views would turn it red. A fixture that does reach the claim is a site whose asked-for view is the unreadable photo while another asked-for view is missing (`sheet_setup("site_b/truncated.jpg", view = "upstream")`, with `views = c("upstream", "downstream")`). It returned `view_missing` on HEAD and `unreadable` under the mutation. So the test title, and the order documented in `@details` ("its views first, before any photo is read"), have no guard.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "Restore the bug and prove the guard fires"

Nothing else found. Checked and clean:
- The round 1 fix: `named` is a function of each `project` value alone, so adding it to `unique()` keeps one key per (project, site).
- Blank and numeric project name parts.
- The name precedence: views, then no_name or bad_name, then the fold-case clash, only among sites still open.
- In-loop clash detection through `placed_id`, and that a photo in `x` is never replaced (`sources`).
- Staging and read-back checks.
- `res$detail` and `res$back` on every return path; no partial `$` match: no sibling key shares the prefix.
- Grid fill in both directions.
- crate#80 is public, and its title matches what it is cited for.
