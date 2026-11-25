# Code-check review, round 1 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD`. Probes ran in a detached worktree of HEAD with
`pkgload::load_all()`; outputs went under R's tempdir. The worktree has been removed. The four
derive test files pass there (`test-derive.R` 54, `test-flk_derive_resize.R` 92,
`test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 43; 0 failed, 0 errors, 0 skipped).

## Checklist read

- code-check-python.md: in full (no rule applies; `data-raw/dependencies_tables.py` only changes two strings).
- code-check.md: every H3 under `## Mechanisms`, prose only (tables and evidence skipped), plus the
  index of "Rules that stand alone", Security and Spreadsheets. None of the stand-alone rules
  needed its full section.
- code-check-r.md: read in full "`tryCatch(warning = )` DISCARDS the value the expression produced",
  "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising…", "`chk::chk_whole_number()`
  passes `Inf` and near-whole doubles", "`tempfile()` lives in the session tempdir…", "`tryCatch()`
  nests its handlers…", "`identical()` on two reader results tests the reader, not the file",
  "A `function(...)` mock hides arguments the real callee no longer accepts". Checked against the
  index line only: `normalizePath()`, base `file.info()` inode, `nzchar(NA)`, `paste()` zero-length,
  `on.exit()` top level, testthat error counting, `expect_message`. About 140 headings not read.
- code-check-shell.md: index only (the diff has no shell; `system2()` is covered under the R rules).
  All headings not read.
- code-check-spatial.md: index only ("A nodata value written to PNG comes back from magick as
  alpha" checked: it does not apply, since no raster is written). All headings not read.

## Findings

- **[severity: bug]** R/derive.R:222 and :235. The note saying what metadata a copy lacks is
  dropped from every `overwritten` and `present` row. `derive_one()` puts `note` on its
  `"file_seen"` result. `derive_rows()` then replaces `res` with
  `organise_existing(...)`, whose list has no `note`, so the test at line 235 never sees it. A copy
  reaches `overwritten` or `present` only through `file_seen`, so the note survives only on
  `copied`. Probe: `exiftool_available()` stubbed FALSE, a make that strips EXIF, `carry = TRUE`.
  Run 1 gives `copied` with "the copy does not carry the photo's time, position, camera…". Run 2
  gives `present` with "the target already holds these bytes". With `overwrite = TRUE` over another
  file it gives `overwritten` with `NA`. So the copy is placed without a time, position or camera,
  and its row says nothing, against the roxygen's "Without ExifTool the copy is made anyway and its
  `detail` says what it does not carry". Fix: save `note <- res$note` beside `sum` and `read`
  (line ~216) and use that saved value at line 235.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

- **[severity: bug]** R/derive.R:195 and :256. A `same_bytes` row's `path` is its own computed
  target, not the file that was written. Rows are grouped by `fold_case(target)`, so
  `a/IMG_0002.JPG` and `b/img_0002.jpg` with the same bytes form one group. Only `lead` is set
  (line 195), and `out$path <- target` (line 256) gives the follower `to/img_0002.jpg`, while the
  only file written is `to/IMG_0002.JPG`. Probe output: row 2 `img_0002.jpg same_bytes <lead's
  checksum>`, and `list.files(to)` is `IMG_0002.JPG`. On a case-sensitive file system (Linux) the
  row names a path that does not exist, but it carries a checksum and size as if it did. So a
  `photo_files` row, or a listing given to a matcher by `path`, points at nothing. The existing test
  covers only names in the same case (`expect_identical(y$path[2], y$path[1])`).
  `flk_organise_rename()` sets `target[g[-1]] <- target[g[1]]` for exactly this case; the derive
  harness does not. The Unicode-normalisation `same_bytes` branch (line ~224) has the same shape: it
  keeps `target[k]`, and it never sets `back[[k]]`. That row reads `same_bytes` with every
  `photo_files` column `NA`, while the roxygen says a `same_bytes` row carries the copy that was made.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

- **[severity: fragile]** R/derive.R:287, :293 and :334. These steps sit outside any handler, and
  the stage folder grows for the whole call. `derive_one()` writes `stage/<k>.<ext>` for every row,
  plus `stage/<k>-source.<ext>` (a full copy of the original) for every row that needs carrying.
  Nothing removes them until `on.exit()` when the call returns. So `flk_derive_strip()` over a
  library, or a HEIC-to-JPEG conversion where every row needs carrying, needs free space in
  `tempdir()` about the size of the whole batch. When the temp disk fills, `writeBin(made$bytes,
  staged)` (287) or `writeBin(bytes, src)` (334) raises. Neither is in a `tryCatch`, so the whole
  call aborts with no rows returned, after earlier copies were already placed in `to`. That breaks
  the contract that one photo that cannot be handled "stops nothing". `made$verify(back)` (293,
  which calls `magick::image_read()` in `derive_verify()`) is also unguarded, so a copy magick
  wrote but cannot read back aborts the batch instead of giving a `failed` row. Fix: unlink
  `staged` and `src` once each row has been placed or refused, and wrap the per-row staging, verify
  and carry steps so that an error becomes a `failed` row.
  - **Rule:** code-check.md "A guard that fails toward pass"

## Not findings (probed, and they hold)

- HEIC orientation: magick 2.9.0 / ImageMagick 6.9.13 applies `irot` and ignores the EXIF
  Orientation of a HEIC, so `image_orient()` does not turn it twice. A carried HEIC copy gets no
  `QuickTime:Rotation` (`-all:all` did not copy `irot`), so it stays upright. `flk_derive_strip()`
  keeps both `irot` and the EXIF Orientation of a rotated HEIC.
- A photo in `x` is never replaced: `organise_existing()` gets `sources` on every `file_seen` path,
  and in-place runs give `exists` whether or not `overwrite` is set.
- Public text: the added lines name no private repo, host or path (the two hits for the word in
  `research/exiftool.md` are the phrase "link pitfall").
