# Review round 1: branch 4-flk-index-read-photos-and-their-metadata (a0a40ea...HEAD)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows skipped). From
  `## Rules that stand alone` I read "A pluralisation marker takes the quantity of whatever was
  substituted last". I did not read the other 22 headings in that part, Security, or
  Spreadsheets and PDFs.
- code-check-r.md: I read 9 headings in full: "Cross-function consistency for label/string
  normalization", "`match()` treats NA as a matchable VALUE, so two unknowns join to each
  other", "`data.frame()` recycles a scalar against a zero-length column", "`system2(stdout =
  TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never
  fires", "`R CMD check` rejects a filename containing a space", "Under `R CMD check`, tests run
  from a temp dir against the INSTALLED package", "`ifelse()` with an all-NA test returns a
  logical vector, whatever `yes` and `no` are", "`readBin(size = 4)` returns NA for exactly 2^31,
  so it cannot read an unsigned 32-bit field". I checked these against the diff from their index
  lines only: `$` partial matching, `nzchar(NA)`, `sort()` collation, `as.POSIXct` format
  inference, `tryCatch(warning = )`, `local_mocked_bindings`, the `function(...)` mock,
  `expect_false(identical())`, testthat tolerance, `sub()` replacement, `.Rbuildignore`, the
  `.git` file in a worktree build, and a `pkg::` call in a test. Not read: about 125.
- code-check-shell.md: checked against its index only. Of its headings, only the `system2`
  argument quoting in `data-raw/fixtures_make-photos.R` applies, and every argument there goes
  through `shQuote`. I read no section; not read: about 100.
- code-check-spatial.md: checked against its index only: "An offset regex must be anchored to a
  time, or a date looks like a zone" (the offset regex matches the whole OffsetTimeOriginal
  field) and the EPSG:4326 notes. I read no section; not read: about 110.

## What I ran (in a detached worktree, since removed)

- `devtools::test()`: FAIL 0, PASS 152, SKIP 0, with ExifTool 13.x and exiftoolr 0.2.10 present.
- `R CMD build` then `R CMD check --no-manual` on the tarball: Status OK, no NOTE or WARNING.
- These probes confirmed behaviour that is correct: an unreadable file (mode 000) and a broken
  symlink each give a row with "cannot read the file"; hidden directories are skipped; an empty
  directory gives typed zero-row tables from both functions; ExifTool matching works for
  `./`, `//`, a trailing `/`, and names holding non-ASCII, a space or a comma.

## Findings

- **[bug]** R/exiftool_read.R:44 — `i <- match(paths, res$SourceFile)` keys ExifTool's results
  on the path exactly as the caller wrote it. exiftoolr expands `~` before it calls ExifTool,
  so `SourceFile` comes back expanded and no row matches. Measured:
  `flk_index_read("~/Projects/repo/flick-4/inst/testdata/photos/site_c")` gives `time_local`
  NA and problem "ExifTool returned nothing for this file" for both photo.heic and photo.png.
  `exiftoolr::exif_read("~/.../photo.png")$SourceFile` is the absolute `/Users/...` path.
  Every non-JPEG under a `~` path therefore loses all its metadata, and the problem blames
  ExifTool. ExifTool also writes `\` as `/` in `SourceFile`, so a path containing a backslash
  should fail the same way on Windows; that case was not measured. A fix: match
  `path.expand(paths)` (with separators normalised) against `SourceFile`, and keep `path` as
  given in the output.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization"

- **[fragile]** R/exiftool_read.R:25-31 — the `if (n == 0L) return(out)` guard comes after
  `data.frame(datetime = rep(NA_character_, n), offset = NA_character_, ...)`, which raises
  when `n` is 0. `exiftool_meta(character(0))` errors with "arguments imply differing number
  of rows: 0, 1" (measured). Today the only caller, `index_fill()`, calls it only when
  `any(backend)` is TRUE, so nothing reaches this. The guard is dead, though, and a new caller
  passing an empty vector gets an error instead of the zero-row frame the guard promises.
  `R/flk_index_read.R:120` (`raw <- data.frame(...)`) has the same shape and is protected by
  `if (length(files))` in its caller.
  - **Rule:** code-check-r.md "`data.frame()` recycles a scalar against a zero-length column"

- **[fragile]** R/jpeg_exif.R:46-47 and :67 — any early end of the segment walk sets `ended`,
  and that always gives the problem "the file ends before its image frame; it may be cut
  short". Two cases get it wrongly:
  1. A JPEG cut short after its frame header but before the scan. `jpeg_meta()` on the first
     520 bytes of `site_a/IMG_0001.JPG` returns width 32 and height 24, and also that problem.
     The row then says the frame was not reached while carrying the frame's size.
  2. A segment whose length field is below 2. That is a malformed file, not a cut-short one,
     and it is reported as cut short.

  The function's contract is that `problem` says what was not read and why, and here it says
  something false. One fix: test `frame` before choosing the message, and give `len < 2L` the
  message "a JPEG segment is malformed".
  - **Rule:** none

- **[fragile]** R/flk_index_link.R:161 — `i <- match(path, rule_path)` lets an `NA` path in `x`
  match an `NA` path in a table `rule`, so that row is linked to the rule row's site and view.
  `x` is documented as "any [data frame] with `path` and `checksum`", so an NA path is a
  possible input. `flk_index_read()` never produces one, and two NA paths in the rule are
  already refused as duplicates. Guard it with `i[is.na(path)] <- NA_integer_`, or refuse an
  NA `path` on either side.
  - **Rule:** code-check-r.md "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"

I checked the remaining areas and found nothing that breaks:
- The TIFF/EXIF parser: offsets, byte order, inline values, rationals and the GPS hemisphere.
- `media_sniff()` and `ftyp_type()`.
- The time functions, which carry no zone and validate the date.
- `index_list()`, which keeps paths as given, sorts radix and skips hidden files.
- The cli pluralisation in both warnings.
- `fixtures_make-photos.R`, which quotes every `system2` argument and reads the exit status.
- The committed logs, which hold no absolute paths.
- The private-repo grep of the diff: hits only in CLAUDE.md, which is exempt.
