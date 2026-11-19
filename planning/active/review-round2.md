# Code-check review, round 2 (#13)

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: read by heading. Read: "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"; "A `skip_if_not()` skips only its own `test_that()` block"; "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "`identical()` on two reader results tests the reader, not the file"; "CSV whitespace: `trim_ws` and `strip.white` do not do what the name suggests"; "`tempfile()` lives in the session tempdir, so a path printed in an error names a file R is about to delete". 6 read; the rest (about 145) not read.
- code-check-shell.md: read by heading. None read, because the diff has no shell. All not read.
- code-check-spatial.md: read by heading. None read, because the diff has no spatial code. All not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows and evidence skipped. No other heading read.

## Clean

No issues found.

## What was measured (R 4.5.2, in throwaway worktrees and a scratch dir; the checkout was not touched)

- **Same result as the old sort on every input the old sort accepted.** I compared `sort_bytes(x, nl)` against `sort(x, method = "radix", na.last = nl)` for `nl` in `NA` and `TRUE`, under both `en_US.UTF-8` and `LC_ALL=C`. The check used `identical()` and also compared the bytes and the `Encoding()` of each returned string. Inputs:
  - ASCII only, with duplicates.
  - An `NA` first, and an all-`NA` vector.
  - `character(0)`.
  - UTF-8-marked strings.
  - An "unknown" non-ASCII string that is not first.
  - Latin-1-marked strings mixed with "unknown" ones, in both orders.
  - UTF-8-marked and "unknown" strings with the same bytes.
  - A string that was already marked "bytes".
  - A named vector.

  Every case the old code did not abort on is identical, names and encoding marks included. The only differences are the cases where the old code aborted ("Character encoding must be UTF-8, Latin-1 or bytes"), and there the new code returns the strings unchanged and in byte order. With `na.last = NA` the `NA`s are dropped and with `TRUE` they are kept last, as before. Marking an ASCII string "bytes" in the key changes neither the order nor the returned value.
- **Later keys.** The accepted tradeoff holds: under radix, an "unknown" non-ASCII string in a later `order()` key did not abort when the first key was tied, when it split the rows, or when it was `NA`. This was measured in both locales.
- **The suite is green and catches both bad versions.** At HEAD it has 127 tests, 0 failed or errored, and 1 skipped (an ExifTool `~` test). I tried two bad versions of `sort_bytes()`:
  - With the old plain radix sort put back, 9 of the new tests fail.
  - With the round-1 `enc2utf8()` version put back, the two C-locale tests fail (test-flk_index_read.R "outside a UTF-8 locale, a non-ASCII path comes back as given and is read", and test-flk_check_duplicates.R "outside a UTF-8 locale, a non-ASCII path is reported as given").
- **CI.** The shared workflow runs on `ubuntu-24.04` only, so `withr::local_locale(c(LC_CTYPE = "C"))` and `skip_if_not_utf8()` behave there as they do on macOS.

## Notes (not findings)

- Unchanged from main, so not caused by this diff: `sort_bytes(what$paths)` at R/flk_index_read.R:160 drops an `NA` the same way `sort()` did. So the C-locale `fs::dir_info()` type-`NA` case from round 1 still says "0 directories could not be opened". This belongs to the follow-up that is already owed.
