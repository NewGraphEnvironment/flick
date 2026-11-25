# Code-check review, round 2 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD` (HEAD 6d2259c). I ran the probes in a detached worktree
of HEAD with `pkgload::load_all()`, writing outputs under R's tempdir, and removed the worktree
afterwards. The four derive test files pass there: `test-derive.R` 66, `test-flk_derive_resize.R`
92, `test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 43, with 0 failed, 0 errors and 0
skipped (`NOT_CRAN=true`, `testthat::test_file()`).

## Checklist read

- code-check-python.md: in full. No rule applies: `data-raw/dependencies_tables.py` changes only
  two string literals.
- code-check.md: the prose of every H3 under `## Mechanisms`, with tables and evidence skipped.
  For "Rules that stand alone", Security and Spreadsheets I read the index only, since none
  touches this diff.
- code-check-r.md: read in full "`tryCatch()` nests its handlers…", "`system2(stdout = TRUE)` warns
  on a non-zero exit instead of raising…" (exiftoolr's `exif_call()` is `system2(stdout = TRUE)`,
  and `exiftool_write()` reads `attr(res, "status")` and collects the warning, so it holds),
  "`ifelse()` with an all-NA test…", "`tempfile()` lives in the session tempdir…" and
  "`chk::chk_whole_number()` passes `Inf`…". I checked these against their index line only:
  `paste()` zero-length, `sub()` one replacement, `normalizePath()`, `identical()` on reader
  results, testthat error counting, and `tryCatch(warning = )`. About 145 headings not read.
- code-check-shell.md: index only, since the diff has no shell. All headings not read.
- code-check-spatial.md: index only, since no raster or vector is written. All headings not read.

## Findings

- **[severity: bug]** R/derive.R:251. In `back[[k]] <- back[[lead[k]]]`, when the lead row placed
  nothing, `back[[lead[k]]]` is `NULL`, and assigning `NULL` through `[[<-` **deletes** element
  `k` of the list. Every later element then shifts down by one. This happens for any `same_bytes`
  row whose lead ended `exists`, `unchanged`, `failed`, `unreadable` or `name_clash`. There are
  two outcomes, both probed on HEAD:
  1. **The whole call aborts.** When the deleted element is the last one, the next line's
     `back[[k]]` raises `subscript out of bounds`. Probe: `flk_derive_strip(x, to, "position")`
     on two copies of `site_a/IMG_0002.JPG`, a photo with no position, in two folders. The lead
     is `unchanged`, and the call ends with `Error in back[[k]] : subscript out of bounds`, so no
     rows are returned. The cause is common: duplicate photos, or a re-run where another file
     already holds the name. Copies placed earlier in the call stay on disk, unreported. This
     breaks the NEWS and roxygen promise that "one photo that cannot be read is a row, not a stop".
  2. **Rows go to the wrong photos, silently.** When a later row was placed, its read-back row
     moves into the slot of the `same_bytes` row. Probe: rows `a/IMG_0002.JPG` and
     `b/IMG_0002.JPG` (the same bytes), then `c/no_exif.jpg`, with another file already at
     `to/IMG_0002.JPG` and `overwrite = FALSE`. The result:
     - row 1 is `exists`;
     - row 2 is `same_bytes` with checksum `0c2d253a…`, which is the checksum of
       **`to/no_exif.jpg`**, a different photo's copy;
     - row 3 is `copied` with every `photo_files` column `NA`.

     So row 2 should read `exists` but claims a copy it does not have, and the real copy has no
     checksum in its row. A listing handed on by `checksum`/`path` is then wrong.

  The round-1 fix restructured this loop but kept the line from 4f2db47. Every test of
  `same_bytes` has a lead that was placed, so this branch never runs under test. Fix:
  `back[k] <- back[lead[k]]`, since single-bracket assignment of a `list(NULL)` keeps the slot.
  Add a test with a lead that places nothing and a placed row after the pair.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" (the `[[<-` NULL
    deletion itself is covered by no heading)

- **[severity: fragile]** R/derive.R:195-198 with :233-240 and :250-256. This is a gap in round-1
  fix (2). A case-fold group member whose lead was itself resolved through the file-system-name
  branch (`res$seen`) still names the lead's *original* target and the wrong row. The `seen`
  branch rewrites `lead[k]` and `target[k]` for the lead only. The members still hold
  `target[g[1]]` as it was before the loop, and the detail written before the loop, "the same
  bytes as <lead>, made by that row", although the lead made nothing. Probe on APFS: the same
  JPEG at `a/café.jpg` (NFC), `b/café.jpg` (NFD) and `c/CAFÉ.jpg` (NFD). `b` and `c` fold to
  one group with lead `b`, and `a` is placed first. The results:
  - row 1 is `copied` at `to/café.jpg` (bytes `63 61 66 c3 a9 …`);
  - row 2 is `same_bytes`, with its path re-pointed to the NFC name;
  - row 3 is `same_bytes` with path bytes `63 61 66 65 cc 81 …`, the NFD spelling, which is
    not the name written, and detail "the same bytes as …/b/café.jpg, made by that row".

  The path still resolves on a file system that folds normalisation, which is the only place
  this branch runs. So this is not a dangling path: one file is listed under two spellings, and
  the detail points at the wrong row. Fix: in the post-loop, follow `lead` to its root, and set
  `target[k]` and the detail from that root.
  - **Rule:** none

- **[severity: fragile]** R/derive.R:197 and :250-256. A group member is never tried when its lead
  fails for a reason that belongs to the lead's path alone. `derive_rows()` marks every follower
  `same_bytes` before the loop, so only the lead is attempted. If the lead's file changed since
  it was indexed, could not be read, or hit `exists` because a folder sits at the target, every
  follower inherits that failure. This holds even when the follower's own file holds the indexed
  bytes and could have been copied. For example: "the copy of the same bytes from a/IMG_0002.JPG
  was not made: the photo changed since it was indexed". I probed this, and it currently hits the
  crash above first. `flk_organise_rename()`, over the same placement helpers, documents and does
  the opposite: "each path is tried in turn until one is placed". The two callers' contracts
  differ on this degenerate input. The failure is reported, not silent, so this is fragile, not a
  bug.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

## Not findings (probed or read, and they hold)

- Round-1 fix (1): `derive_place()` carries `sum`, `back` and `note` through
  `organise_existing()`, and `derive_rows()` sets `detail` to the note for `present` and
  `overwritten`. The new test covers it.
- Round-1 fix (3): every per-row step runs inside one `tryCatch`, and each failure becomes a
  `failed` row. The stage folder is emptied after each row (including ExifTool's
  `_exiftool_tmp`, since `all.files = TRUE`), and the folder itself is removed `on.exit`. The
  strip `make()` cleans its own tempfile.
- No error can arrive after a copy is placed: nothing that can raise runs after
  `organise_place()` or `organise_existing()` returns inside the handler. So a `failed` row never
  stands for a file that was in fact written.
- A photo in `x` is never replaced: `sources` holds every row's path, including unreadable rows,
  and `organise_existing()` checks it on each `file_seen`.
- The `media_type` filter cannot produce an NA subscript: rows with an NA type are already
  `unreadable` before the `startsWith()` step.
- `exiftool_write()` refuses a non-absolute, non-ASCII or multi-line path before ExifTool runs,
  and treats a non-zero exit status as a failure.
- Public text: the added lines name no private repo, host or local path.
