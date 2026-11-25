# Review: HEIC guard for CI (#7, PR #25), round 1

## Checklist read

- All five indexes (`index-code-check*.md`).
- `code-check-python.md`: the whole file. None of it applies; the diff is R only.
- `code-check.md`, under `## Mechanisms`: "A guard that fails toward pass", "A proxy is not the property" and "Restore the bug and prove the guard fires" in full, plus the opening prose of the other H3s.
- `code-check-r.md`: "A `skip_if_not()` skips only its own `test_that()` block", "`tryCatch(warning = )` DISCARDS the value the expression produced", "Tests that silently do not run", "Under `R CMD check`, tests run from a temp dir against the INSTALLED package".
- `code-check-shell.md`, `code-check-spatial.md`: nothing in the diff uses their tools.

## Verdict

Clean. No issues found.

## What was checked, and how

1. **Every test that reads or writes HEIC through magick is covered.** I grepped `heic` across `tests/testthat/*.R`. Only `test-flk_derive_resize.R` sends HEIC through magick, at three places:
   - line 66, the format test, which now skips;
   - line 80, the carry test's HEIC cases, which are added only when the guard passes;
   - line 200, the batch test, which adapts.

   `flk_derive_strip()` uses ExifTool and never magick, so `test-flk_derive_strip.R:174` is gated by `derive_setup(exiftool = TRUE)`. `flk_derive_rotate()` has no HEIC test. `test-flk_index_read.R` reads HEIC only through ExifTool or the sniffer. The `@examples` of resize and rotate index only `site_a`. The failing CI run (45536153010) reported exactly three failures: resize lines 69, 70 and 196. These are the format test and the batch test, which are the paths the diff changes.

2. **Can the guard error?** No. The read, write and read-back all sit inside `tryCatch(error = function(e) FALSE)`, wrapped in `isTRUE()`. A missing fixture gives `system.file() == ""`, `image_read("")` then errors, and the guard returns FALSE. A missing magick package fails the namespace lookup, which is caught; `derive_setup(magick = TRUE)` skips before that point anyway. A warning would pass through as a test warning, not a failure or a wrong answer.

3. **Can the guard pass where the derive code fails?**
   - **Path read versus byte read.** The guard reads the fixture by path, while `derive_image()` reads it from bytes. The fixture's major brand is `heic` (`ftypheic` at offset 4), so ImageMagick's magic-byte detection picks the same coder for a blob as the `.heic` extension does for a path.
   - **The read-back.** The guard's second read is a byte read of the HEIC it encoded, the same call `derive_verify()` makes. The write is `image_write(format = "heic")` in both. Format case does not matter: `info$format` is `"HEIC"` in derive.
   - **The guard is stricter than the format test needs.** That test converts HEIC to JPEG, so it needs only decode, but the guard also requires encode. Where decode works and encode does not, the test skips rather than fails, so it fails toward a skip, never toward a false pass.

4. **`system.file(..., package = "flick")` works under both runners.** Under `devtools::test()`, pkgload's shim maps it to `inst/`. Under `R CMD check`, the installed package has `testdata/photos/site_c/photo.heic`: `.Rbuildignore` does not exclude it. `photos_copy()` and `test-flk_index_read.R:871` already resolve the same tree this way.

5. **Measured in a detached worktree with the staged diff applied** (removed afterwards):
   - Unmodified (macOS, magick reads and writes HEIC): `magick_heic()` is TRUE (0.012 s), and the file runs 17 tests with 0 failed, 0 errors and 0 skipped.
   - With `magick::image_read` made to error on HEIC input (by path or by bytes), simulating the runner's missing decoder: 0 failed, 0 errors, 1 skipped (the format test). The batch test passes with the HEIC `unreadable`.
   - With `magick::image_write(format = "heic")` made to error, simulating a decoder with no encoder: 0 failed, 0 errors, 1 skipped (the format test). The batch test passes with the HEIC `failed`.
   - **Restoring a defect.** I planted `if (identical(back$media_type, "image/heic")) return("planted")` at the top of `derive_verify()`, editing the source in the worktree and then running `load_all()`. With magick working, this makes a good HEIC into a `failed` row. The batch test went red (1 failure), and the carry test went red too. With the HEIC moved out of `good`, the batch test still catches the defect it was written for wherever magick can do the round trip, and the six non-HEIC good files are still asserted `copied`. A missing `by` entry gives `NA %in% ...`, which is FALSE, so that also fails.
