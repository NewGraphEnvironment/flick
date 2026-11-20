# Review round 1: branch 17-non-ascii-paths-outside-a-utf-8-locale-f (HEAD 0ce7a1e, base f9b50dc)

## Checklist read

- code-check-python.md: in full (none of it applies; no Python in the diff beyond a `python3 -c` one-liner in a test helper).
- code-check-r.md: read by heading, 6 read: "Tests that silently do not run", "Cross-function consistency for label/string normalization", "`paste()` with a zero-length argument returns length ONE, not zero", "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent", "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared", "`normalizePath()` renames through a symlink and returns a missing path as it was". About 124 not read.
- code-check-shell.md: read by heading, 0 read (the diff has no shell scripts; the `system2("sh", ...)` call in a test helper quotes its arguments). About 120 not read.
- code-check-spatial.md: read by heading, 0 read (no spatial code). All not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, `|` table rows skipped. No other headings read.

## Findings

- **[severity: bug]** R/flk_index_read.R:140, 156-158, 171: `flk_index_read("empty_dir/")` now recurses until R stops it with `node stack overflow`. A folder holding only hidden files does the same. `join()` uses `paste0(d, name)` when `d` ends in `/`, and `paste0("dir/", character(0))` is `"dir/"`, not `character(0)`. So an empty listing gives `full = "dir/"`. Before this branch, `type` came from `fs::dir_info()` (length 0), so the phantom entry was never selected. Now `type` is read from `full` itself, so the phantom gets type `"directory"` and `walk("dir/")` is called on itself with no end (`recurse = TRUE` is the default).
  - Measured in a detached worktree: at HEAD, `flk_index_read(paste0(tempdir_empty, "/"))` returns the error "node stack overflow", and so does a folder holding only `.hidden`. At f9b50dc both return a 0-row tibble. Without the trailing slash, HEAD returns 0 rows.
  - Fix: make `join()` return `character()` for zero-length `name` (or guard `if (!length(names))` before typing). A test with an empty folder given as `"dir/"` would have caught it, since the existing trailing-slash test uses a non-empty folder.
  - **Rule:** code-check-r.md "`paste()` with a zero-length argument returns length ONE, not zero" ; code-check.md "Zero-length, empty, and unset are three different things"

- **[severity: bug]** R/flk_index_link.R:139-147 (`link_by_pattern`): in a C or POSIX locale, a non-ASCII pattern `rule` marked "unknown" now fails. It used to work. Such a rule is a literal in a script that `Rscript` parses with no `LANG`, or one read with `readLines()`, `read.csv()` or `commandArgs()`: the job this branch targets. The paths are now marked UTF-8 before `regexpr()`, so R translates the pattern from native (C) to UTF-8. That warns "unable to translate '/(?<site>site_<c3><a9>)/' to UTF-8" and then aborts with "regular expression is invalid UTF-8".
  - Measured under `LC_ALL=C Rscript`, with path and rule both built from raw bytes (so both are "unknown"): at HEAD, the warning and then that error. At f9b50dc, `site` is `site_é` (bytes `73 69 74 65 5f c3 a9`), with no warning.
  - The new test passes only because its rule is built from `e_acute`, a `"é"` literal, which is marked UTF-8. `link_by_table` normalises its rule's text (`text_native(rule$path)`), but `link_by_pattern` leaves `rule` as given.
  - Fix: give `rule` the treatment the paths get. For the UTF-8 pass, a copy re-marked UTF-8 when it is "unknown" and valid UTF-8 (`path_fs(text_native(rule))` or equivalent). For the bytes pass, its bytes.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization" ; code-check.md "A fixture that cannot reach the failure mode"

## Checked and not raised

- `check_order()` passes "unknown" non-ASCII `site`/`view`/`key`/`first` to `order(method = "radix")`, which errors when its *first* key is "unknown" non-ASCII ("Character encoding must be UTF-8, Latin-1 or bytes"). Here the first key is always ASCII `check`, and later keys are compared by bytes. Measured: no error with two non-ASCII sites or two non-ASCII names, in C or UTF-8.
- `anyDuplicated(views)` runs before `text_native(views)`, but in a C locale it already counts one view under two marks as a duplicate (measured), so no duplicate rows get through.
- The `local_mocked_bindings(list.files = ..., .package = "base")` test: the mock does reach flick's namespace (measured), so the test does test what it says.
- `exiftool_alias()` extension and `ext != basename(arg)` comparison under `useBytes`; `check_text()`'s `gsub("[[:space:]]", useBytes = TRUE)`; `path_tidy()`'s byte split; `fold_case()` restoring the locale through `on.exit`: no failure found.
