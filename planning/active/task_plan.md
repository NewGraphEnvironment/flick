# Task: A non-ASCII path not marked UTF-8 aborts flk_index_read() and the checks (#13)

`sort(method = "radix")` raises "Character encoding must be UTF-8, Latin-1 or bytes" on a string whose encoding is `unknown`, even in a UTF-8 locale. `list.files()`, `read.csv()` and `commandArgs()` return non-ASCII strings marked `unknown`, so `flk_index_read()` and every `flk_check_*()` abort with an unclassed error on such a path, and the rest of the set is not read.

## Context

R's `sort()` and `order()` with `method = "radix"` raise "Character encoding must be UTF-8,
Latin-1 or bytes" on a non-ASCII string marked `unknown`, even in a UTF-8 locale (probed on
this Mac, R in `en_US.UTF-8`). `list.files()`, `read.csv()` and `commandArgs()` return such
strings, so a caller who lists files with base R, or reads rows back from a CSV, gets an
unclassed abort, and nothing in the set is read or checked. Probes found the defect is wider
than the issue names:

- `flk_index_read()`: `index_list()`'s final sort (`R/flk_index_read.R:173`). As the issue says.
- every check: `check_rows()` sorts each row's paths and `check_order()` orders by `project`,
  `site`, `view`, `key` and the first path (`R/check.R:34`, `:42`). So a site or view named
  with a non-ASCII character in a links table read from a CSV aborts `flk_check_views()`
  too, not only a path.
- `flk_index_link()`: orders its rows by `checksum, site, view` (`R/flk_index_link.R:104`), so
  a non-ASCII site or view from a table rule read from a CSV, or captured by a pattern from
  such a path, aborts it.

`enc2utf8()` fixes each case: it marks the string UTF-8 (converting first in a non-UTF-8
locale), `identical()` still holds against the original, and a radix sort of the result works
even where the bytes are not valid UTF-8 (probed). It also means exiftoolr writes the path
into its UTF-8 argument file correctly in a non-UTF-8 locale (`R/exiftool_read.R:26`).

## Decided at the gate (owner approved the plan, 2026-11-19)

1. **Scope: every text value that reaches a radix sort, not only paths.** Paths in
   `flk_index_read()` and the checks as the issue proposes, plus `flk_index_link()` and the
   `project`/`site`/`view`/`key` columns the checks sort. Same defect, same one-call fix; the
   issue's "if we do it" sentence is false while a non-ASCII site still aborts. The issue body
   is edited to say so.
2. **Where: at the funnel each family already has.** `path` in `flk_index_read()` right after
   its argument checks; in the checks, inside `check_rows()`, which every check's output passes
   through and which sets every column `check_order()` sorts, so a future check cannot miss
   it; in `flk_index_link()`, `path`, `project` and the table rule's `site`/`view`.
3. **The non-ASCII file is made in the test, not shipped in `inst/testdata/`.** `R CMD check`'s
   "portable file names" check objects to a non-ASCII file name in the package, and a copy of
   an existing fixture under a new name needs no change to `data-raw/fixtures_make-photos.R`.
   Test sources stay ASCII (`"é"`); tests skip where the locale is not UTF-8
   (`l10n_info()$"UTF-8"`), since `list.files()` there would not return the name as written.
4. **Machine change: crate 0.20.0 -> 0.21.0 on this Mac.** flick's DESCRIPTION requires
   `crate (>= 0.21.0)` (since #11), and `load_all()` refuses the installed 0.20.0, so no test
   runs until it is upgraded: `pak::pak("NewGraphEnvironment/crate@v0.21.0")`, which records
   the commit; uninstall is `pak::pak("NewGraphEnvironment/crate@v0.20.0")`. Only flick pins a
   floor on it here.

## Phase 0: Environment
- [ ] Upgrade crate 0.20.0 -> 0.21.0 (decision 4); confirm `packageVersion("crate")` and that
      `devtools::test()` runs green on the branch before any change

## Phase 1: Failing tests (restore-the-bug first)
- [ ] `test-flk_index_read.R`: a copy of a JPEG fixture renamed `é.jpg`, listed with
      `list.files(full.names = TRUE)` (asserting its `Encoding()` is `"unknown"`, so the test
      reaches the case), indexes with a checksum and no problem; the same file found by
      listing its directory gives the same row
- [ ] same file: a path marked `unknown` by hand (`Encoding<-`) also indexes, so the test does
      not depend on how `list.files()` marks names on a given platform
- [ ] where ExifTool is present, a `é` copy of the HEIC fixture reads its metadata through
      the ExifTool backend (skip without ExifTool)
- [ ] `test-flk_check_duplicates.R` and `test-flk_check_read.R`: rows written with
      `write.csv()` and read back with `read.csv()` (paths come back `unknown`) give the same
      problems as the rows themselves
- [ ] `test-flk_check_views.R`: links whose `site` and `view` are non-ASCII and marked
      `unknown` report as ASCII ones do
- [ ] `test-flk_index_link.R`: a table rule with a non-ASCII `site` marked `unknown`, and a
      pattern rule capturing a non-ASCII site from an `unknown` path, both link
- [ ] Run them on the unfixed code and record that each fails with the encoding error

## Phase 2: Fix
- [ ] `R/flk_index_read.R`: `path <- enc2utf8(path)` after the argument checks
- [ ] `R/check.R`: `check_rows()` passes `paths` (each element) and the text columns through
      `enc2utf8()`; comment says why (radix sort, `unknown` marks)
- [ ] `R/flk_index_link.R`: `enc2utf8()` on `path`, `project`, and the table rule's columns in
      `link_by_table()`'s `col()`
- [ ] Phase 1's tests pass; whole suite, `lintr::lint_package()`, `devtools::document()`

## Phase 3: Docs and issue
- [ ] Roxygen of `flk_index_read()`'s `path`: say a path is returned marked UTF-8 (the one
      visible change: `Encoding()` of a non-ASCII path), and the same for the checks' `paths`
- [ ] NEWS.md bullet under the development heading
- [ ] Edit #13's body to the widened scope (decision 1)

## Validation
- [ ] Tests pass
- [ ] `/code-check` clean (once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved: every new test is run against the unfixed code first and must
fail with "Character encoding must be UTF-8, Latin-1 or bytes"; after the fix it passes.
`devtools::check()` before the PR, to confirm no non-ASCII file or source reached the package.

