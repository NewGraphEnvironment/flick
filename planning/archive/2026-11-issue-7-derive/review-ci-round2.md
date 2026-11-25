# Review: HEIC guard for CI (#7, PR #25), round 2

## Checklist read

- All five indexes (`index-code-check*.md`).
- `code-check-python.md`: the whole file. None of it applies, because the diff is R only.
- `code-check.md`, `## Mechanisms`: the section prose, and "A guard that fails toward pass" in full. Of the other H3s I read the opening prose, with most attention on "A proxy is not the property", "Restore the bug and prove the guard fires" and "A wrapper's exit is not the work".
- `code-check-r.md`, by heading: "Under `R CMD check`, tests run from a temp dir against the INSTALLED package", "Tests that silently do not run", "A `skip_if_not()` skips only its own `test_that()` block", "`tryCatch(warning = )` DISCARDS the value the expression produced", "testthat counts an uncaught error under `error`, not `failed`" and "`tempfile()` lives in the session tempdir…".
- `code-check-shell.md`, `code-check-spatial.md`: nothing in the diff uses their tools.

## Verdict

Clean. No issues found.

## What this round checked that round 1 did not

1. **What the runner actually did.** I read the log of the failing run, 45536153010 (job 138943127543).
   - The test summary was `[ FAIL 3 | WARN 0 | SKIP 38 | PASS 785 ]`, and the batch test's HEIC row came back `unreadable`. So on the runner, magick's byte read of the HEIC raises an error, not a warning, and `derive_image()`'s `tryCatch(error =)` turns it into a row.
   - The guard reads the same file by path. ImageMagick chooses the HEIC coder from the `ftypheic` magic for both a path and a blob, so the guard's read errors there too, inside its own `tryCatch`. The guard returns FALSE.
   - On that runner, the batch test's new `else` branch receives `"unreadable"`, and the format test skips at line 66.
   - `checking examples ... OK` passed on the same run.

2. **Whether warnings fail CI.** They do not, so the premise in the brief is wrong. rcmdcheck's `error_on = "warning"` acts on R CMD check WARNINGs. A testthat warning is not one of those. `test_check()` passes `stop_on_warning` through to `test_dir()`, where the default is `FALSE` (measured with `formals(testthat::test_dir)$stop_on_warning`).
   - So a magick warning could not fail the check even if one escaped.
   - None does: on this Mac, `withCallingHandlers()` around `magick_heic()` caught 0 warnings (magick 2.9.0, ImageMagick 6.9.13-29).

3. **R CMD check against the installed package, from its temp dir.** I applied the staged diff in a detached worktree and ran `rcmdcheck(args = c("--no-manual", "--as-cran"), build_args = "--no-manual")`. Result: 0 errors, 0 warnings, 0 notes, and `testthat.Rout` read `[ FAIL 0 | WARN 0 | SKIP 3 | PASS 963 ]`.
   - The guard's `system.file(..., package = "flick")` resolves inside the installed package. `inst/testdata/photos/site_c/photo.heic` ships, since `.Rbuildignore` does not match it.
   - "Checking for detritus in the temp directory" was OK. The HEIC encode writes to a raw vector, not to a file.
   - `testthat::test_file()` of the resize tests under `load_all()` gave 0 failed, 0 errors, 0 warnings and 0 skipped.

4. **When magick is called.** `magick_heic()` is only defined at helper load and never called there, so a machine without magick sources the helpers safely.
   - It is called three times, each inside a test that has already run `derive_setup(magick = TRUE)`, which skips where magick is missing.
   - A read of an empty path (`image_read("")`) raises "path must be URL, filename or raw vector", and the guard catches it, so a missing fixture gives FALSE.

5. **Which way the guard fails.** The guard is independent of the derive code: it calls magick directly, never `flk_derive_*`. So a derive regression that made every HEIC unreadable would still meet a TRUE guard on a capable machine, and the batch test would go red.
   - Suppose the guard wrongly returned FALSE where HEIC works. The batch test's `else` branch would get `"copied"`, which is not in `c("unreadable", "failed")`, and the test would fail rather than pass quietly. Only the format test would skip in that case.
   - A missing `by` entry gives `NA %in% …`, which is FALSE, so that case fails too.

6. **Other places that would fail without HEIC support or without ExifTool.**
   - Examples:
     - `flk_derive_resize` reads only `site_a`.
     - `flk_derive_rotate` reads `IMG_0002.JPG`.
     - `flk_derive_strip` runs under `@examplesIf flick:::exiftool_available()`.
   - Tests: `test-flk_derive_strip.R:176/182` use ExifTool only, and their file skips without it (CI listed every strip test as skipped). `test-flk_derive_rotate.R` has no batch over `s$x` and no HEIC. `test-flk_index_read.R` reads HEIC through the sniffer or ExifTool, not magick. In `test-flk_derive_resize.R`, the carry test's HEIC cases (line 80) are gated by both `exiftool_here()` and the guard.
   - A capable magick with no ExifTool still gives `copied`. `derive_verify()` takes the size from magick, not the index reader, and with no ExifTool `derive_carry()` returns a note rather than a failure for a non-JPEG copy. So in that case the guard's TRUE matches the batch test's expectation.

## Considered, not a finding

The runner's test log carries hundreds of `sh: 1: exiftool: not found` lines. They come from `exiftool_available()` probing through exiftoolr on every call. This was there before the diff, is stderr noise rather than a failure, and the diff neither adds nor removes any.
