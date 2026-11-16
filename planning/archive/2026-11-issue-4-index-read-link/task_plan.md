# Task: `flk_index_*`: read photos and their metadata into rows (#4)

## Problem

flick has no functions (#3 set their names and families). Listing photos is done today by three fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_pull_by_str()` lists one site's photos whose names contain some text. Photos must live in `data/photos/<site>`, the default site is a global object, the text is read as a regular expression, and the working directory is cut out of the path.
- `fpr_photo_document_all()` lists every photo under a directory, where a photo is a jpg, jpeg or png.
- `fpr_photo_paths_to_copy()` picks a site's photos by view in a fixed order and keeps the first ten. The order is a table inside fpr, and ten is one submission's limit.

Metadata is read through exifr, which has had no commit by a person in 12 months and needs Perl (`research/dependencies.md`). Nothing computes a checksum, so nothing can tell an original from a copy with the same name.

## Decided at the gate (owner, 2026-11-16)

- **Build now, against crate's registered schemas.** crate#67 closed through crate PR crate#69.
  Both functions return `crate::crt_schema_conform()` output. Extra columns pass conform, so
  flick adds two: `problem`, which says why a file could not be read (crate's decision log
  leaves this to the producer), and `orientation`, the EXIF rotation, which `derive` needs.
- **Time: no zone is ever invented.** The owner chose wall-clock text, offset, and a UTC
  instant only when an offset exists. crate registered the same three facts under other
  names, and flick uses crate's: `time` (a UTC POSIXct, NA when there is no offset),
  `time_local` (`YYYY-MM-DDTHH:MM:SS`) and `time_offset` (`+HH:MM`, or NA). Subseconds are not
  carried, because crate's `time_local` form has none. *Reject this plan to keep the
  owner's names instead.*
- **JPEG metadata: flick's own base-R reader.** exif is not taken. Its easyexif parser has
  no `OffsetTimeOriginal`, writes `0` for an absent GPS position, aborts the whole vector at
  the first file it cannot parse, and reads width and height from EXIF, which a resized copy
  often leaves stale. A data-raw script logs this on the fixtures.
- **Non-JPEG metadata (HEIC, PNG, TIFF) through exiftoolr**, in Suggests, wrapped behind
  flick's function. Without it, the row still carries path, checksum, size and media type,
  and `problem` names what to install.
- **Installs approved** (each verified by version after install):

  | what | how | installed → target | uninstall |
  |---|---|---|---|
  | ExifTool | `brew install exiftool` | none → current | `brew uninstall exiftool` |
  | exiftoolr | `pak::pak("exiftoolr")` | none → 0.2.10 | `remove.packages("exiftoolr")` |
  | exif | `pak::pak("exif")` | none → 0.1.1 (comparison log only) | `remove.packages("exif")` |
  | crate | `pak::pak("NewGraphEnvironment/crate")` | 0.16.0 → 0.17.0 | reinstall 0.16.0 |

- **Fixtures are tagged by ExifTool**, an independent writer, so the reader is not checked
  against its own output.
- **crate is imported as `crate (>= 0.17.0)`, with `Remotes: NewGraphEnvironment/crate`**
  (a floor in Imports, no suffix on the remote). crate#68 may rename the `nge` source family.
  flick holds `"nge"` in one internal constant, so a rename is a one-line change.

## Folded in from the Plan review (`review-plan.md`, 2026-11-16)

Every finding is taken. In short: the name with a space is made at test time, not shipped; the
conform round-trip is replaced by direct type assertions on the internal builder's output;
columns are built from one typed prototype (no `fs_path`/`fs_bytes`, `time` tz `UTC`); the
JPEG reader walks segments by length, picks the `Exif\0\0` APP1, skips IFD1, bounds-checks
every offset and turns a malformed file into a `problem`; a thumbnail fixture tests that the
frame size is the main image's; per-file `tryCatch`; `path` may be a file; PNG sizes from IHDR
in base R; HEIC by compatible brands; ExifTool GPS through Composite tags; relative-path,
offset-arithmetic and `flick_unplaced` tests; DESCRIPTION moves to the start of Phase 2; dplyr
is recorded as deferred. `time` takes DateTimeOriginal only, with no fallback to CreateDate or
DateTime, which record other events.

## Phase 0: Machine
- [x] Install the four in the table; record versions in `findings.md`

## Phase 1: Fixtures
- [x] `data-raw/fixtures_make-photos.R`: tiny non-square images from magick, tagged by
  ExifTool (`system2`), written to `inst/testdata/photos/` (under 100 KB in all). Cases:
  - full tags with offset `-07:00`, BC GPS (N/W), make and model, orientation 6
  - a resized copy with the same name in a sibling folder, keeping stale EXIF pixel sizes
  - a time with no offset; S/E GPS
  - no EXIF block; Motorola (big-endian) byte order
  - a name holding `.`, `(` and a space
  - a text file named `.jpg`; a truncated JPEG; a PNG's bytes under a `.jpg` name
  - PNG and HEIC (`sips`) tagged by ExifTool, for the backend
  - an empty file; a JPEG carrying an EXIF thumbnail (whose SOF must not be read as the frame)
- [x] Log ExifTool's read-back of every fixture to `data-raw/logs/fixtures_make/` (with a README)

## Phase 2: Tests first, `flk_index_read()`
- [x] DESCRIPTION Imports, Suggests (exiftoolr, withr) and Remotes first, so `load_all` resolves
- [x] `tests/testthat/test-flk_index_read.R`, fixtures copied to a tempdir outside the working
  directory. Covers the issue's five cases:
  - fixed text with `.` and `(`
  - a path outside the working directory comes back as given
  - an original and its resized copy are two rows, with two checksums and the frame's sizes
  - no EXIF, and not an image, are rows that say so
  - no offset means NA `time`, while `time_local` is kept

  And these:
  - checksum equals `digest` SHA-256
  - both byte orders
  - GPS signs by hemisphere
  - media type from bytes, not extension
  - extension matching ignores case, and `ext` is an argument
  - zero files gives a typed 0-row tibble
  - an unreadable file (chmod 000; skipped on Windows and as root) is a row with `problem`
  - column types asserted directly (no fs classes, `time` tz UTC), and the names cover `photo_files`
- [x] Confirm they fail

## Phase 3: `flk_index_read()`
- [x] `R/flk_index_read.R`: `flk_index_read(path, ext = c("jpg","jpeg","png","tif","tiff","heic","heif"), contains = NULL, recurse = TRUE)`
  - `contains` is fixed text matched on the file name
  - paths stay as given (`fs::dir_ls`), sorted with `method = "radix"`
  - errors are classed `cli` aborts; a missing `path` aborts
- [x] `R/jpeg_exif.R` (internal): the APP1 TIFF header in both byte orders. Reads IFD0 (Make,
  Model, Orientation), the Exif IFD (DateTimeOriginal, OffsetTimeOriginal) and the GPS IFD
  (rationals plus refs to signed degrees), and width and height from the SOF frame
- [x] `R/media_type.R` (internal): magic bytes for jpeg, png, tiff, gif, webp, heic/heif and
  mp4/quicktime; NA plus a `problem` otherwise
- [x] DESCRIPTION: Imports cli, chk, crate (>= 0.17.0), digest, fs, tibble; Suggests
  exiftoolr; Remotes. Tests pass

## Phase 4: `flk_index_link()`
- [x] Tests, then `R/flk_index_link.R`:
  `flk_index_link(x, project, rule)` turns `flk_index_read()` rows into `photo_links` rows
  (`checksum`, `project`, `site`, `view`; form keys NA)
  - `rule` is either a regex with named groups `site` and/or `view` over `path`, or a data
    frame of `path`, `site`, `view`
  - a file the rule does not place, or a row with no checksum, raises a classed warning
    (`flick_unplaced`) naming the paths, and gets no link row
  - one checksum at two paths with the same site and view gives one row

## Phase 5: exiftoolr backend
- [x] `R/exiftool_read.R` (internal): one exiftool call per batch of non-JPEG files, with
  numeric GPS. Without exiftoolr or ExifTool, `problem` names what to install. Tests are
  `skip_if_not` ExifTool, so they skip in CI

## Phase 6: Evidence and research
- [x] `data-raw/exif_compare-fixtures.R` runs `exif::read_exif()` on the JPEG fixtures and
  logs what it gets wrong, against ExifTool's read-back
- [x] Revise `research/dependencies.md`: exif is not taken (measured); exiftoolr is wrap,
  confirmed; build is chosen for JPEG; crate is taken
- [x] Revise `research/boundary.md`: the photo table is now crate's two tables, with flick's
  extra columns; update `research/README.md`

## Phase 7: Docs
- [x] Roxygen with runnable examples on `system.file("testdata/photos", package = "flick")`
- [x] Revise these to say the index family exists:
  - the README's "no functions yet" line, with an example and its real output
  - CLAUDE.md's "No functions yet" bullet
  - NEWS
- [x] `devtools::document()`, `lintr::lint_package()`, `pkgdown::check_pkgdown()`, `devtools::check()`

## Phase 8: Issues
- [x] crate#68 body: add the photo indexer as a caller passing `"nge"`, in words (crate is
  public and flick is private)
- [x] flick#4 body: add `## Decisions` (this section) and the two-function split

## Validation
- [x] Tests pass (`devtools::test()` and `devtools::check()`, 0 errors, 0 warnings)
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

Verification:
- Each reader test is mutation-checked: break the byte order, drop the GPS ref sign, or take
  width from EXIF instead of SOF, and the test goes red.
- The tests' expected tag values are the ones ExifTool wrote, and the log shows ExifTool
  reading them back.
- Types asserted directly on the output, since conform is idempotent and a round-trip cannot fail.
