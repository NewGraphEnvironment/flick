# Code-check review, round 1 (#13)

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: read by heading. Read: "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"; "A library call that dispatches on a global option is not a pure function"; "Cross-function consistency for label/string normalization"; "Tests that silently do not run"; "A `skip_if_not()` skips only its own `test_that()` block"; "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "`identical()` on two reader results tests the reader, not the file"; "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared"; "`read.delim()` quotes by default, so a `"` in a field silently swallows rows". 9 read; the rest (about 140) not read.
- code-check-shell.md: read by heading. None read: the diff uses no shell. All not read.
- code-check-spatial.md: read by heading. None read: no spatial code in the diff. All not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows skipped). No other heading read.

## Findings

- **[severity: bug]** R/flk_index_read.R:176, R/flk_index_read.R:162, R/check.R:36 — `enc2utf8()` rewrites a non-ASCII path's bytes in a locale that is not UTF-8. In a C/POSIX locale (`LC_ALL=C`: a container or cron job with no `LANG`) it turns an "unknown" `é` (bytes `c3 a9`) into the literal text `<c3><a9>`, still marked "unknown". The path that comes back then names no file. Measured on R 4.5.2: I loaded `origin/main` and HEAD in throwaway worktrees and ran both under `LC_ALL=C` on a folder holding `b.jpg` and `é.jpg` (two copies of one fixture):
  - `flk_index_read(c(".../b.jpg", ".../é.jpg"))`. On main: both paths come back as written, both with checksum `325d5db3…`. On HEAD: the second path is `.../<c3><a9>.jpg`, its checksum is `NA` and its `problem` is "cannot read the file". A readable photo is now reported as unreadable, under a path that does not exist.
  - `flk_check_duplicates(data.frame(path = <same two>, checksum = "aa", size = 1))`. On main, `file.exists(unlist(y$paths))` is `TRUE TRUE`. On HEAD it is `FALSE TRUE`: the returned path names no file, so a caller acting on the report cannot find it.

  On main the non-ASCII path worked whenever it was not first in the sort, and aborted loudly when it was. On HEAD it is rewritten wherever it falls, and nothing warns. A Latin-1 locale (`en_US.ISO8859-1`) is not affected: there `enc2utf8()` re-encodes, and R translates back for file calls, so both rows matched main. The comment at R/flk_index_read.R:119 ("the mark changes no byte in a UTF-8 locale") is true only for a UTF-8 locale, and nothing guards the other case. The same goes for the new docs and NEWS ("Paths come back marked UTF-8"): in the C locale the result is marked "unknown", and an ASCII path is never marked at all. The new tests cannot see this, because every one starts with `skip_if_not_utf8()`. One possible shape: mark rather than translate, and only where the native encoding is UTF-8 (`if (l10n_info()[["UTF-8"]]) enc2utf8(x) else x`). Elsewhere, sort by an order computed on a copy with `Encoding(copy) <- "bytes"`, which leaves the returned strings untouched.
  - **Rule:** code-check-r.md "A library call that dispatches on a global option is not a pure function" ; code-check.md "A guard that fails toward pass" ; code-check.md "A fixture that cannot reach the failure mode"

## Notes (not findings)

- Already on main, under `LC_ALL=C`: `fs::dir_info()` returns a non-ASCII entry as `<c3><a9>` with type `NA`. The walk then pushes `NA` into `closed`, and the `flick_unlisted` warning reads "0 directories could not be opened", because `sort()` drops the `NA`. Main and HEAD behave the same, so this diff did not cause it. It belongs with the follow-up already owed for byte-invalid names.
- I re-measured the accepted tradeoff and it holds: under radix, a non-ASCII "unknown" string in a later `order()` key does not abort. I tried it after a tied first key, after a split first key, alone, and after an `NA`. `tools:::.check_packages_used_in_tests()` on HEAD reports nothing.

/Users/airvine/Projects/repo/flick-4/planning/active/review-round1.md
