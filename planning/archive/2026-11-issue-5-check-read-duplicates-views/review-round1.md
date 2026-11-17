# Code-check round 1: branch `5-flk-check-report-missing-views-duplicate` (#5)

Reviewed `git diff origin/main...HEAD` (planning/ excluded) at `6b3f93e`, the changed files in full,
and `R/flk_index_read.R`, `R/flk_index_link.R` and `R/crate.R` for context. Full suite at HEAD:
96 blocks, 0 failed, 0 errors, 1 skipped (the ExifTool burst test).

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (tables skipped). The 21 headings
  under "Rules that stand alone", Security and Spreadsheets/PDFs were not read; none applies to
  this diff.
- code-check-r.md, read by heading (23): Tests that silently do not run; testthat counts an
  uncaught error under `error`; A `skip_if_not()` skips only its own block; Base name shadowing in
  formal args; Cross-function consistency for label/string normalization; `$` on a list
  partial-matches; Inserting a helper between a roxygen block and its function; `nzchar(NA)`;
  `paste()` with a zero-length argument; Under `R CMD check`, tests run against the INSTALLED
  package; `sort()` and `order()` collate by `LC_COLLATE`; `vapply(..., USE.NAMES = FALSE)`;
  `match()` treats NA as a matchable VALUE; `unlist()` prefixes a `split()` group's name; `cli`
  reads `{.name}` as a STYLE; `[[` on a named ATOMIC vector; `data.frame()` recycles a scalar
  against a zero-length column; A `pkg::` call in a test; `bind_rows()` of all-`NULL`;
  `c(name = x)`; `normalizePath()` renames through a symlink; Base `file.info()` has no inode
  column; `ifelse()` with an all-NA test. Not read: the other headings (about 98).
- code-check-shell.md and code-check-spatial.md: no heading read; this diff has no shell or
  spatial code.

## Findings

- **[severity: bug]** R/flk_check_duplicates.R:57-75 — a symbolic link to a file, or one file
  reached through two path spellings, is reported as two files with the same bytes.
  `flk_index_read()` lists a link to a file as a file (R/flk_index_read.R:137), and does not
  normalise paths (overlapping roots such as `c(d, file.path(d, "."))` give each file twice under
  different strings). `flk_check_duplicates()` treats every distinct path string as a distinct
  file, so the report reads "2 files have the same bytes" for one file and a link to it. That
  mislabels the files in exactly the report a caller acts on by deleting: removing the "duplicate"
  that is the real file leaves only a dangling link, and the photo is gone. A folder of links to
  selected originals, made for a report, is the ordinary way to meet this. The same paths also
  appear as separate files in `flk_check_views()`'s `paths`. Nothing in the roxygen mentions links.
  Probe (run read-only against the repo):
  ```r
  pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
  d <- tempfile(); dir.create(d); dir.create(file.path(d, "selected"))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"),
            file.path(d, "a.jpg"))
  file.symlink(file.path(d, "a.jpg"), file.path(d, "selected", "a_link.jpg"))
  y <- flk_check_duplicates(flk_index_read(d))
  y$detail; y$paths[[1]]
  #> "2 files have the same bytes"   .../a.jpg  .../selected/a_link.jpg
  flk_check_duplicates(flk_index_read(c(d, file.path(d, "."))))$detail
  #> "4 files have the same bytes"   (one file and one link)
  ```
  Options: group paths by the file they reach (`fs::file_info(path, follow = TRUE)` device and
  inode) before counting, and either drop a group whose paths all reach one file or report it as
  a separate problem; or flag a link row in the index so the check can say which path is the
  link. Whichever is chosen, a test with a symlink fixture (skipped on Windows) pins it.
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: fragile]** tests/testthat/test-flk_check_views.R:41-53 — "one photo's bytes at two
  paths at one view is not a repeat" cannot fail for the defect it names. It builds the links with
  `flk_index_link()`, which already removes rows that repeat `checksum`, `site` and `view`
  (R/flk_index_link.R:103), so `flk_check_views()` only ever receives one link and never runs the
  `unique()` that decides the case. Restored the defect in a detached worktree (both
  `s <- unique(sum_[here & view %in% v])` lines in R/flk_check_views.R, 139 and 143, changed to
  `s <- sum_[here & view %in% v]`, so links are counted rather than distinct bytes):
  test-flk_check_views.R still ran 13 blocks with 0 failed and 0 errors. The mutation does change
  behaviour on input the documented contract allows. `links` is "any with `checksum`, `site` and
  `view`", and crate's `photo_links` legitimately repeats those three columns for one photo linked
  from two form records (`record_id` differs):
  ```r
  pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
  photos <- system.file("testdata", "photos", package = "flick")
  x <- flk_index_read(photos, ext = "jpg")
  rule <- data.frame(path = file.path(photos, "site_a/IMG_0001.JPG"), site = "site_a", view = "upstream")
  links <- suppressWarnings(flk_index_link(x, "example", rule))
  two <- rbind(links, links); two$record_id <- c("r1", "r2")
  flk_check_views(x, two, views = "upstream")
  #> HEAD: 0 rows.  With the mutation: view_repeated, "2 different photos show view upstream".
  ```
  Building `links` in the test as two rows with one checksum (as above, or by `rbind()` of the
  `flk_index_link()` result with itself) lets the test reach the case and go red under the
  mutation.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "Restore the bug and prove the guard fires"
