# Code check, CI fix round 3 (#7, PR #25): the whole failed log, and the Linux runner against macOS

## Checklist read

- `code-check-python.md`: read in full. Nothing in the diff is Python.
- `code-check.md`: the prose of every H3 under `## Mechanisms`. The rules that bear on this diff are:
  - "A guard that fails toward pass": which way `magick_heic()` fails.
  - "A proxy is not the property": `magick_config()$heic` as a stand-in for "can decode and encode".
  - "A fixture that cannot reach the failure mode": its closing paragraph on case- and Unicode-folded spellings, a folding disk on a Mac against a non-folding one on Linux CI.
  - "Verification that reads its own output".
  - "Restore the bug and prove the guard fires".
- `code-check-r.md`, by heading:
  - "A `skip_if_not()` skips only its own `test_that()` block"
  - "Tests that silently do not run"
  - "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"
  - "`tryCatch(warning = )` DISCARDS the value the expression produced"
  - "testthat counts an uncaught error under `error`, not `failed`"
  - "`[[` on a named ATOMIC vector with an absent key is an error, not `NULL`"
- `code-check-shell.md`, `code-check-spatial.md`: their index lines. The diff uses none of their tools.

## Verdict

Clean. No issues found.

## What was checked

### 1. The whole failed log (run 45536153010, job 138943127543)

**The runner.**
- Ubuntu 24.04.5, R 4.6.2.
- Locale: `collate C.UTF-8`, `ctype C.UTF-8`, `tz UTC`.
- magick 2.9.1 on the system ImageMagick 6.9.12.98 (`libmagick++-6.q16`). setup-r-dependencies installed no libheif package, so the libheif in use is the one already on the runner image.
- exiftoolr 0.2.10 is installed, but there is no `exiftool` binary. The dozens of `sh: 1: exiftool: not found` and `Can't open perl script` lines come from `exiftool_available()` probing through `exiftoolr::exif_version()`. They are stderr noise, not failures.

**R CMD check.**
- Every step before tests is OK, `--as-cran` included, with no NOTE or WARNING.
- Examples pass.
- The only ERROR is in tests: `[ FAIL 3 | WARN 0 | SKIP 38 | PASS 785 ]`.
- Detritus and the check directory are clean.

**The three failures are all the HEIC path.**
- `test-flk_derive_resize.R:69` and `:70`: the HEIC-to-JPEG conversion's `media_type` and size are NA. Line 68, the name, passed, because the target is named before the read.
- `:196`: in the `good` vector, `actual[6]` is `"unreadable"`. Position 6 is `site_c/photo.heic`, so the row failed at `derive_image()` with an error, not a crash, and not a blank image.

All three are the paths the diff changes. Nothing else failed on Linux.

**The 38 skips. None hides a defect the next run would hit.**
- **34 skips, "ExifTool and exiftoolr are not installed", and 1 skip, "ExifTool is not installed".** These are honest skips: `exiftool_here()` requires both exiftoolr and an `exiftool` on PATH, and the runner has no binary. The flows workflow does not install ExifTool, so the next run skips the same 35 tests.
  - Consequence: CI never exercises the ExifTool half of `derive`, which covers strip, carry and `tags_of`. That is a coverage gap, not a failure.
  - The tests that cover the no-ExifTool branch did run on Linux and passed. These are "without ExifTool, a HEIC is a row that names what to install" and the two resize tests that mock `exiftool_available()` to FALSE.
- **1 skip, `_pkgdown.yml` not in the built package.** This is expected under R CMD check.
- **2 skips, file-system specific:**
  - `test-derive.R:234`: "needs a file system that folds Unicode normalisation".
  - `test-flk_organise_rename.R:263`: "the file system keeps composed and decomposed names apart".

  Both are gated on what the file system does, as the closing paragraph of "A fixture that cannot reach the failure mode" asks. Each skips on the side where its premise does not hold, and its sibling runs on the other side.

**A case-sensitive file system.**
- The derive harness groups targets by `fold_case(target)` (`R/derive.R:212`). The grouping is a string fold, not a question to the disk, so two different photos with one name are `name_clash` on both file systems.
- The fixtures hold no case-variant pair, only two byte-different `IMG_0001.JPG` at `site_a/` and `resized/site_a/`. So the `name_clash` assertion at line 193 does not depend on folding, and it passed on Linux.
- The `seen` and `clash` branches in `derive_place()` ask the disk, through `organise_id()`, and their tests passed on Linux too.

### 2. The diff

**`magick_heic()` cannot error and cannot pass falsely.**
- The read, write and read-back all sit inside `tryCatch(error = FALSE)`, wrapped in `isTRUE()`.
- A missing fixture (`system.file() == ""`) or a missing magick package each errors inside the `tryCatch`, so the guard returns FALSE.
- A warning reaches testthat as WARN, which does not change the verdict.

**The guard agrees with the derive code in every combination:**

| magick on the machine | `magick_heic()` | resize, keeping the HEIC format | line 200 expects |
|---|---|---|---|
| no decoder | FALSE | `derive_image()` errors: `unreadable` | `unreadable` or `failed` |
| decoder, no encoder | FALSE | `image_write()` errors in `make()`: `failed` | `unreadable` or `failed` |
| both | TRUE | `copied` | `copied` |

- In the third row, a read-back that fails would fail in `derive_verify()` too, since it uses the same `magick::image_read(out)` call. Either way the outcome falls inside the accepted set.
- The `copied` outcome needs no ExifTool. Without it, a HEIC row has no time, position or camera, so `derive_lost()` is empty and nothing is carried. A machine with full libheif and no ExifTool still gets `copied`.

**Measured on macOS**, in a detached worktree with the staged diff applied (since removed):
- magick unmodified: `magick_heic()` is TRUE and `magick_config()$heic` is TRUE. The resize file has 0 failed, 0 errors, 0 skipped and 119 passing expectations.
- `magick::image_read` mocked to error on HEIC (by path, or by bytes with `ftypheic` at offset 4), as on the runner: `magick_heic()` is FALSE, and the file has 0 failed, 0 errors, 1 skipped (the format test, line 66) and 102 passed. The batch test passes with the HEIC row `unreadable`.
- `magick::image_write(format = "heic")` mocked to error: the result is the same, 0 failed, 0 errors, 1 skipped and 102 passed, with the HEIC row `failed`.

**Line 200.** `by["site_c/photo.heic"]` indexes a named character vector with `[`, so a missing name gives `NA`. `NA %in% c(...)` is FALSE, so a lost row fails loudly rather than passing.

### 3. Out of the diff's scope

**The comment's cause is not measured.** The helper's comment gives the reason as "Ubuntu's libheif has no HEVC decoder". The log shows only that magick could not read the fixture. It does not show why: a decoder plugin package not installed on the image is as likely a cause as no decoder in libheif at all. The code does not depend on this sentence.
