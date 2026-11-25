# Code-check review, round 4 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD` (HEAD 9b6ba1f), with round 3's fix alone (`03edc4f..9b6ba1f`)
read first. I ran the probes in a detached worktree of HEAD with `pkgload::load_all()`, wrote
outputs under R's tempdir, and removed the worktree afterwards. The four derive test files pass
there with `NOT_CRAN=true`: `test-derive.R` 79, `test-flk_derive_resize.R` 98,
`test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 48. None failed, errored or skipped.
ExifTool 13.55, with magick and exiftoolr installed.

## Checklist read

- code-check-python.md: in full. No rule applies: `data-raw/dependencies_tables.py` only changes
  string literals.
- code-check.md: the prose of every H3 under `## Mechanisms`, skipping the tables and evidence
  blocks. For "Rules that stand alone", Security and Spreadsheets I read the index only, since
  none touches this diff.
- code-check-r.md: read in full: "`$` on a list partial-matches…", "`tryCatch()` nests its
  handlers…", "`tryCatch(warning = )` DISCARDS the value…", "`ifelse()` with an all-NA test…",
  "`[[` on a named ATOMIC vector…", "`match()` treats NA…", "`nzchar(NA)` is TRUE…", "`paste()`
  with a zero-length argument…", "`identical()` on two reader results…", "`tempfile()` lives in
  the session tempdir…", "`sub()` takes one replacement…", "Base `file.info()` has no inode
  column…", "`normalizePath()` renames through a symlink…", "`readBin(size = 4)`…", "Cross-function
  consistency for label/string normalization". The other 117 headings were not read.
- code-check-shell.md: index only. The diff has no shell. No headings read.
- code-check-spatial.md: index only. No raster or vector is written. No headings read.

## Round 3's fixes

- **(a)** No ExifTool and a non-JPEG copy: the note now says "could not be checked". This holds
  for that branch. It is the same predicate `index_fill()` uses to choose its reader
  (`media_type == "image/jpeg"`). But the proxy it fixed, "the read-back is NA, so the copy lacks
  it", is still live in the branch **with** ExifTool, for a JPEG copy (Finding 2).
- **(b)** `what = "position"` now deletes `-gps:all= -*gps*=`, and the verifier asks `*GPS*`. The
  IPTC Extension case is fixed. But the comment, `research/exiftool.md` and the new test name all
  say the verifier now asks "a wider question than the deletion", and it does not.
  - `-*gps*=` and `*GPS*` are one pattern: ExifTool tag names are case-insensitive.
  - `-gps:all=` is a subset of it, since every EXIF GPS-group tag is named `GPS…`.

  So the deleter and the verifier again ask the same question. The wider-question test only
  passes because it mocks the deleter narrower. A position held under a name without "GPS" is
  missed by both (Finding 1).

## Enumeration

Each place where one fact is described twice:

| # | place | the two descriptions | verdict |
|---|---|---|---|
| 1 | `strip_args("position")` vs `strip_verify(, "position")` | deletion `-gps:all= -*gps*=`; check `*GPS*` | **finding 1**: the same pattern, so the check cannot see what the deletion misses (probed below) |
| 2 | `strip_args("all")` vs `strip_verify(, "all")` | `-all=`; a sample (GPS, dates, camera) | holds. The sample is accepted by design. Probed: `-all=` also removes `XMP-dwc:DCDecimalLatitude` and `XMP-drone-dji:Latitude` |
| 3 | `derive_lost()`'s `said` vs `derive_carry()`'s `c(time = "time_local", …)` | field → word, word → field | holds: the two are exact inverses over the same three keys |
| 4 | `derive_had()`'s `cols` vs `said`'s names | `time_local`, `gps_lat`, `camera` | holds |
| 5a | the read-back's NA standing for "the copy lacks it": no ExifTool, non-JPEG copy | `derive_carry()` L355 | holds (round 3's fix) |
| 5b | the same NA, with ExifTool, JPEG copy, after the carry | `left` at L371-372 is read by `flk_index_read()`, which for a JPEG is flick's own EXIF-only reader; the carry writes tags in their source groups (XMP for a PNG or TIFF whose metadata is XMP) | **finding 2** (probed below) |
| 5c | the same NA, no ExifTool, JPEG copy, where `had` came from a non-EXIF group (a row indexed earlier with ExifTool) | L361-364 | the same root as 5b. Folded into finding 2 |
| 6 | `derive_carry()`'s "flick reads a JPEG itself" vs `index_fill()`'s reader choice | `identical(back$media_type, "image/jpeg")` vs `sniff$type == "image/jpeg"` | holds |
| 7 | `derive_format()`'s allowed set vs its error message | two copies of `c("jpeg","png","tiff","webp")` in one function | holds (in step) |
| 8 | `derive_ext()` vs `media_ext()` | jpeg→jpg, tiff→tif, png, webp | holds for all four formats `derive_format()` admits |
| 9 | `derive_media_type()` vs `media_sniff()` | the four IANA strings | holds (identical spellings) |
| 10 | `media_ext()`'s `"img"` fallback vs ExifTool's need for a matching extension | GIF, `image/heic-sequence` | holds. Probed: ExifTool identifies a `.img` GIF by its magic number, and strip and resize with carry both `copied` it |
| 11 | `derive_verify()`'s size: dims made vs magick's decode of the bytes made | | holds. It decodes the encoded bytes, not the in-memory image. A blind spot shared with magick is accepted (a HEIC's coded size) |
| 12 | `derive_verify()`'s media type: reader vs `derive_media_type(format)` | | holds |
| 13 | `sum` of the bytes made vs the read-back `checksum` | L313-316 | holds. After a carry, `sum <- back$checksum` is not re-checked, but an NA makes `organise_copy()` fail the row |
| 14 | `exiftool_write()`'s absolute-path regex vs `exiftool_arg()`'s | the second also admits UNC `\\\\` | holds. `exiftool_write()` only ever receives `tempfile()` and `stage` paths |
| 15 | `bytes_type()` (64 bytes) vs `index_fill()` (64 bytes) | both `media_sniff()` | holds |
| 16 | `placed_id` vs `sources` | both `organise_id()` | holds |
| 17 | `fold_case()` grouping vs the file system's fold (`seen`/`clash`) | | holds (round 3) |
| 18 | post-loop `cols` (`flk_proto_files()`) vs `back`'s columns (`flk_index_read()`) | the same proto | holds |

## Findings

- **[severity: bug]** R/flk_derive_strip.R:343-348 with :354-371 and :329-331. `what = "position"`
  leaves a position held under a tag name without "GPS", and calls the photo `unchanged`.
  - **The two descriptions are one pattern.** `strip_args()` deletes tags matching `*gps*`, and
    `strip_verify()` checks tags matching `*GPS*`. So the verifier agrees with the deletion by
    construction, and the comment at :350-353 ("a wider question than any deletion, so a position
    held under a name the deletion missed is seen") is false.
  - **Where such tags live.** ExifTool 13.55 can write position tags whose names lack GPS (from
    `exiftool -listw` and `-listx`):
    - `XMP-dwc:DCDecimalLatitude`/`Longitude` and `DCVerbatimLatitude`/`Longitude`/`Coordinates`
      (Darwin Core, used for species-occurrence photos);
    - `XMP-drone-dji:Latitude`/`Longitude`;
    - `XMP-Device:EarthPosLatitude`/`Longitude`.
  - **Probe** (`site_b/no_exif.jpg` given each pair, then `flk_derive_strip(x, to, "position")`):
    - `dwc_only`, `dji_only` and `device_only` are each `unchanged`, with "the photo holds no
      position to remove", and the tags are still in the photo;
    - EXIF GPS plus `DCDecimalLatitude` is `copied` with detail `NA`, and the copy still holds
      `XMP-dwc:DCDecimalLatitude: 54.39`.

    `what = "all"` is not affected: `-all=` removes all three.
  - **What it contradicts:**
    - the detail string;
    - the comment at :324-325 ("a photo whose position ExifTool missed is never called
      unchanged");
    - NEWS ("only the position, wherever a tag holds it");
    - `research/exiftool.md` ("a wider question than the deletion").

    The roxygen at :269-271 states the name rule exactly, so it is consistent, but it is a
    privacy function's scope set by spelling. This is the round 3 shape again, one axis over.
  - **Fix:**
    - Delete the named non-GPS position tags as well (`-XMP-dwc:DCDecimalLatitude=`, …,
      `-XMP-drone-dji:Latitude=`, `-XMP-Device:EarthPos*=` or similar).
    - Make the verifier a real superset: `*GPS*`, `*Latitude*`, `*Longitude*`, `*Coordinates*`.
      Exclude the non-position names it would also catch (`ISOSpeedLatitudeyyy`/`zzz`, an EXIF
      tag, and `AFCoordinatesAvailable`) by an explicit list, so that anything else it finds
      fails the row.
    - Add a fixture holding a Darwin Core position.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "Verification that reads its own output"

- **[severity: bug]** R/derive.R:370-378, with :321-327. With ExifTool installed, a JPEG copy whose
  metadata ExifTool did carry is reported as not carrying it.
  - **The cause.** `derive_carry()` writes `-tagsfromfile src -all:all`, which copies each tag
    into its own group. For a PNG or TIFF whose time, position or camera is held in XMP
    (`XMP-exif:DateTimeOriginal`, `XMP-exif:GPSLatitude`, `XMP-tiff:Make`), the copy gets them in
    XMP. `flk_index_read()` reads the original through ExifTool, which takes XMP, so `had` is
    full. It reads the JPEG copy with flick's own reader, which reads EXIF only. So `left`
    (:371-372) takes "the JPEG reader read NA" as "the copy lacks it", the same proxy round 3
    fixed in the no-ExifTool branch.
  - **Probe** (`site_c/photo.png` given `-all=` and then those three XMP fields; it indexes with
    time, position and camera):
    - `flk_derive_resize(x, to, 8, format = "jpeg")` is `copied` with detail "the copy does not
      carry the photo's time, position, camera: ExifTool could not write it to image/jpeg";
    - ExifTool's own read of that copy shows `XMP-exif:DateTimeOriginal`, `XMP-exif:GPSLatitude`
      and `XMP-tiff:Make`/`Model`, all present;
    - the same photo made a PNG or TIFF copy is `copied`, with the three columns filled.
  - **Why it matters.** The note is false, and it blames ExifTool. The roxygen's promise also
    fails: "so it indexes as the same moment". The copy's row, and any later `flk_index_read()`
    of it, has no time, position or camera, though the file holds them. The no-ExifTool JPEG note
    (:361-364) has the same root, where `had` came from a non-EXIF group of a row indexed earlier
    with ExifTool.
  - **Fix**, either of:
    - (a) Write the three facts into EXIF explicitly, as well as `-all:all`
      (`"-EXIF:DateTimeOriginal<DateTimeOriginal"`, `"-GPS:all<Composite:GPS*"` or the
      lat/lon/ref tags, `"-IFD0:Make<Make"`, `"-IFD0:Model<Model"`). Then the JPEG reader sees
      them, the copy indexes as the same moment, and "could not write it" means what it says.
    - (b) At least take `left` from ExifTool's own read of the staged copy (`exiftool_meta()`,
      available in this branch), not from `flk_index_read()`, and word the note by which reader
      saw what.

    (a) fixes the documented property; (b) fixes only the note.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A fix lands in one of two callers that share a harness"
