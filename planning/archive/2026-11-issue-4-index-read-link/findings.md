# Findings — `flk_index_*`: read photos and their metadata into rows (#4)

## Issue context

**If we do it:** one call turns a folder of photos into rows: where each file is, the SHA-256 of its bytes, its size, when and where it was taken and by which camera. Every other family reads those rows, and a file that cannot be read is a row that says so. **If we never do:** photos go on being found by pieces of their names, matched by file name alone, and a resized copy that shares its original's name goes on being mistaken for it.

## Problem

flick has no functions (#3 set their names and families). Listing photos is done today by three fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_pull_by_str()` lists one site's photos whose names contain some text. Photos must live in `data/photos/<site>`, the default site is a global object, the text is read as a regular expression, and the working directory is cut out of the path.
- `fpr_photo_document_all()` lists every photo under a directory, where a photo is a jpg, jpeg or png.
- `fpr_photo_paths_to_copy()` picks a site's photos by view in a fixed order and keeps the first ten. The order is a table inside fpr, and ten is one submission's limit.

Metadata is read through exifr, which has had no commit by a person in 12 months and needs Perl (`research/dependencies.md`). Nothing computes a checksum, so nothing can tell an original from a copy with the same name.

## Proposed Solution

The `index` family, `flk_index_<detail>()`: files on disk in, one row per file out.

- **Read:** every file under the paths given, with the extensions that count as photos as an argument. Each row carries `path`, `checksum` (SHA-256, hex), `size`, and what the metadata gives: time taken and its offset from UTC (or that it has none), position, camera, pixel size and media type. A file that cannot be opened is a row with the reason.
- **Site and view** are not guessed from names. A caller gives a rule (a pattern over the path, or a table that names them), and a file the rule does not place is reported.
- The rows are shaped for the photo table in crate once that schema is registered, and for the file listing that the package holding our photo store already reads (`path`, `size`, `checksum`).

Dependencies, from the survey, each provisional until tested here on fixture files:

- checksums through digest, which gives the string crate's receipts hold;
- metadata through exif for JPEG, with exiftoolr wrapped behind flick's function for what exif cannot read. If exif does not read the fixtures correctly, flick reads the tags itself.

Tests, each on fixture files, that the old code fails:

- a file name holding `.` or `(` is found by fixed text;
- photos outside the working directory are listed with the path given;
- an original and its resized copy with the same name are two rows with two checksums;
- a JPEG with no EXIF block, and a file that is not an image at all, are rows that say so;
- a time with no offset is not presented as UTC.

## Waits on

- ~~The photo-table schema in crate: NewGraphEnvironment/crate#67.~~ Done: released in crate v0.17.0 as `nge/photo_files` and `nge/photo_links`, two tables rather than one, with a three-column time; the comment below says what that changes here.

Relates to #3




## Comment of 2026-11-16 (crate v0.17.0)

The photo schemas this waits on are registered in crate v0.17.0 (NewGraphEnvironment/crate#67, released as https://github.com/NewGraphEnvironment/crate/releases/tag/v0.17.0). Conform rows with `crate::crt_schema_conform(x, "nge", "photo_files")` and `crt_schema_conform(x, "nge", "photo_links")`.

What changed from the shape this issue assumed:

- **Two tables.** `photo_files` has one row per file, keyed by `(checksum, path)`; required are `path`, `checksum` (SHA-256 of the bytes, 64 lowercase hex, the same string `digest::digest(path, algo = "sha256", file = TRUE)` gives) and `size` (double, bytes). Site and view, and any form record, go in `photo_links` (`checksum`, `project`, then `form`, `source_version`, `record_id`, `site`, `view`), one row per thing a photo shows.
- **Time is three columns.** `time` is a UTC instant, missing when the camera wrote no offset; `time_local` is the wall clock rewritten from EXIF's `YYYY:MM:DD HH:MM:SS` to `YYYY-MM-DDTHH:MM:SS`; `time_offset` is `+HH:MM`/`-HH:MM` (UTC as `+00:00`). Give `time` resolved: crate refuses text with a non-UTC offset but reads text with no zone as UTC.
- **Position** is `gps_lon`, `gps_lat`, taken as EPSG:4326; EXIF's `GPSMapDatum` is not carried.
- **Copies:** `derived_from` holds the original's checksum.
- **Unreadable files:** the schema has no column for why; a column of the indexer's own passes `crt_schema_conform()` untouched. The `identified` grade (`crt_schema_grade()`) is false for a row whose `checksum`, `path` or `size` is missing.

The reasoning is in crate's `decisions/nge/20261116_photo_tables.md`.


## exif, read from its source (2026-11-16, Ironholds/exif default branch)

- Parser is a bundled easyexif (`src/exif.h`); its `EXIFInfo` struct has no `OffsetTimeOriginal`.
- `read_exif()` docs: absent values are `""` for character columns and `0` for numeric, so a
  missing GPS position reads as 0, 0.
- `read_exif_()` throws on the first file it cannot open or parse, so one bad file loses the
  whole vector.
- `image_width`/`image_height` come from EXIF tags, not the image frame.
- `subject_distance` is filled from `copyright` (a bug, not one flick needs).

## crate v0.17.0 photo schemas

`nge/photo_files` (key `checksum`, `path`; required `path`, `checksum`, `size`) and
`nge/photo_links` (key `checksum`, `project`, `site`, `view` for a link with no record).
Extra columns pass `crt_schema_conform()`. crate#68 (open) may rename `nge` to `newgraph`.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| Plan review: conform round-trip cannot fail | Probe: `crt_schema_conform()` is idempotent, passes `fs_path`/`fs_bytes` through and adds no missing optional column; types are asserted directly instead |

## Machine (Phase 0, 2026-11-16)

ExifTool 13.55 (Homebrew; the install also upgraded `xz` to 5.8.4 and ran Homebrew's cleanup),
exiftoolr 0.2.10, exif 0.1.1, crate 0.16.0 -> 0.17.0 (github, `3342381`).

## Listing keeps the path as given (Phase 3)

`fs::dir_ls()` tidies a path it lists (`T//Rtmp` became `T/Rtmp`), so a listed path was not
the directory as given. `index_list()` joins the directory exactly as written to the file's
path from `list.files()`. Hidden files are skipped (`all.files = FALSE`).

## Mutation checks on `flk_index_read()` (2026-11-16)

Each mutation was applied to the committed tree, `devtools::test(filter = "flk_index_read")`
run, and the file restored with `git checkout`. All five go red:

| mutation | failures |
|---|---|
| byte order inverted in `tiff_tags()` | more than the reporter's cap (offset, time, UTC row) |
| GPS latitude not signed by its ref | 1 |
| frame size from a byte search for `FFC0` (reaches the thumbnail) | 1 |
| offset sign inverted in `exif_time_utc()` | 2 |
| `contains` read as a regular expression | 3 |
| `flk_index_link()`: de-duplication removed | 2 |
| `flk_index_link()`: unplaced warning removed | 6 |

## `flk_index_link()` (Phase 4)

An invalid PCRE pattern warns and then errors, so the pattern is compiled once on `""`
inside `tryCatch(error =, warning =)` and refused with `flick_error_rule`; the paths are
matched after. Unreadable rows (no checksum) get their own warning class,
`flick_unlinkable`, apart from `flick_unplaced`.

## Code-check round 1 (`review-round1.md`)

Four findings, all fixed with a test each, and each test fails with its bug restored:
ExifTool's `SourceFile` is the `~`-expanded path, so a `~` path lost all non-JPEG metadata
(matched now on `path.expand()` with `/` separators); `exiftool_meta()` and `index_fill()`
built zero-row frames by recycling a scalar; a JPEG cut after its frame was reported as cut
before it, and a segment length under 2 as cut short; `match()` paired an NA path with an
NA table path.

## Code-check round 2 (`review-round2.md`)

Three findings, none inside a round 1 fix; all fixed, each test fails with its bug restored:
an IFD pointer of TIFF type 13 was dropped by `read_ifd()` (time, offset and position lost
with no problem); `list.files()` passes over a directory it cannot open, so its files were
neither rows nor problems (now a `flick_unlisted` warning, and the directory given is always
checked, since `list.dirs()` on a closed one returns nothing); empty files and non-images
were linked to sites (every empty file shares one SHA-256), now `flick_unlinkable` when
`media_type` is NA.

## Code-check round 3 (`review-round3.md`)

The mechanism the reviewer named for rounds 1 to 3: **a fact handed across a boundary, each
side written as though the other reads it the same way.** Three findings, all fixed with a
test that fails with the bug restored. The first sits **inside round 1's fix**, which matched
ExifTool's rows on the way back and never asked how the paths went in:

- a relative path starting with `-` reached ExifTool as an option (reproduced: a file named
  `-Comment=pwn` turned a read into a write of `photo.png`), and one starting with `#` as a
  comment. flick now hands ExifTool absolute paths (`exiftool_arg()`, the directory
  normalised, the name kept) and refuses a path holding a line break;
- the two readers checked GPS differently (a void fix or a missing hemisphere was reported by
  the JPEG reader and not by ExifTool's). Both now call `gps_finish()`, and ExifTool is asked
  for tags by group (`-G1 -a`) so the reader sees the GPS block's own refs and status;
- an offset written inside a time string (XMP, QuickTime) was dropped, so the row claimed the
  camera recorded none. `exif_time_local()` now parses subseconds, an offset or `Z` after the
  time, refuses other trailing text, and an offset that disagrees with OffsetTimeOriginal
  gives no instant.

Gotcha: `exiftool -GPSStatus=V` fails ("matches more than one PrintConv"); write the raw value,
`-GPSStatus#=V`.

## Enumeration: every boundary a fact crosses in the diff (2026-11-16)

Found by grepping `R/` for every call into another reader or writer, and listing the pairs
of flick's own functions that hand each other a value. Each has a verdict and its evidence.

| boundary | fact | verdict | evidence |
|---|---|---|---|
| caller -> `index_list()` | path as written | holds | test "paths come back as given" (abs, relative, `./`, `../`) |
| `list.dirs()`/`file.access()` -> `list.files()` | which directories are walked | holds | test "a directory that cannot be opened"; round 3 probed hidden and symlinked dirs |
| `fs::path_ext()` -> `ext` | extension, any case | holds | test "extensions are an argument" |
| `file.size()`, `digest::digest(file = TRUE)` -> crate receipt | size double, SHA-256 hex | holds | test "the checksum is the SHA-256 crate's receipts carry" |
| `readBin()` header -> `media_sniff()` | media type from bytes | holds | tests "media type from the bytes", HEIC brand |
| flick -> ExifTool argument file | each path one argument | fixed r3 | tests "named like an ExifTool option", "line break" |
| ExifTool `SourceFile` -> rows | matching back | fixed r1, r3 | test "matched back to the paths given" |
| ExifTool groups -> fields | which group's tag | fixed r3 | `pick()` with group preference; PNG and HEIC tests |
| JPEG reader vs ExifTool reader -> time | `exif_time_local()` for both | holds | one function, called once on both readers' strings |
| ... -> offset | `exif_time_offset()` for both, plus the time's own | fixed r3 | tests "offset written inside the time", "two offsets that differ" |
| ... -> GPS | `gps_finish()` for both | fixed r3 | test "both readers report a void fix and a missing hemisphere" |
| ... -> camera | `exif_camera()` for both | holds | one function |
| ... -> orientation | 1 to 8 filter in both | holds, narrower in JPEG | the JPEG reader takes SHORT only, as EXIF specifies; accepted |
| ... -> width, height | SOF frame (JPEG), PNG IHDR, ExifTool `File:` | holds | tests "resized copy", "thumbnail", PNG without ExifTool |
| `flk_proto_*()` -> `crt_schema_conform()` | columns and types | holds | tests "columns carry the schema's types", conform on every return |
| `flk_index_read()` rows -> `flk_index_link()` | path, checksum, media_type | fixed r2 | test "an empty file and a file that is not an image are not linked" |
| caller rule -> `regexpr()` | named groups over path | holds | tests on patterns, invalid pattern refused |
| caller table -> `match()` | path as written | fixed r1 | test "an unknown path is not matched" |

Nothing listed sits above its source of truth.

## Code-check round 4 (`review-round4.md`)

Five findings; two sit **inside round 3's fixes**, so the loop went on. All fixed, each test
fails with its bug restored:

- the line-break check ran on the caller's path, but ExifTool was handed
  `normalizePath(dirname())`, which resolves links (reproduced: a link to a directory named
  `a\n-Comment=pwned` wrote to another photo). `exiftool_arg()` now joins a relative path to
  the working directory as written, resolving nothing, and the check runs on that string;
- round 3's GPS rewrite dropped a video's position (QuickTime `GPSCoordinates` arrives only as
  Composite). Composite is now used whenever there is no GPS block, before XMP. A video's
  `CreationDate` is read as its time (with the offset written in it); QuickTime `CreateDate`
  is not, since cameras disagree with the standard about its zone;
- an unreadable offset inside a time string left no problem;
- ExifTool's JSON leaves number-like strings unquoted (`Model=1.10` came back as 1.1):
  `-api structformat=jsonq` quotes every value;
- `list.files(recursive = TRUE)` follows a link cycle (one file listed 33 times). One walker
  now lists and checks access together and does not follow a link to a directory; both are
  reported as `flick_unlisted`.

Also from the enumeration check: EXIF's OffsetTimeOriginal is used only with EXIF's own
DateTimeOriginal (not with an XMP time); TIFF width and height name `IFD0` after `File`
rather than relying on ExifTool's listing order; a file gone after listing is a row of its
own instead of failing exiftoolr's whole call; exiftoolr's warning when ExifTool prints
nothing is muffled, since those files are rows saying ExifTool returned nothing.

## Enumeration, revised after round 4 (2026-11-16)

**What flick hands ExifTool** (`exiftool_meta()`): one string per file, `exiftool_arg()`,
absolute, no link resolved, refused if it holds `\r` or `\n`, and only for files that exist.
Tested: option-like and `#` names, a line break in the working directory, a gone file.

**What flick takes from ExifTool's output**, every read, from
`grep -nE 'pick(_from)?\("|one\("' R/exiftool_read.R`:

| field | read from, in order | then | tested |
|---|---|---|---|
| time | `ExifIFD:`, `XMP-exif:DateTimeOriginal`, any other group | `Keys:`, `ItemList:`, `UserData:CreationDate` | PNG, HEIC, XMP-only PNG, MOV |
| offset | `ExifIFD:OffsetTimeOriginal`, only with an ExifIFD time | the offset written in the time | pairing test, clash test, unreadable offset |
| make, model | `IFD0:`, `Keys:`, `QuickTime:`, any other | | PNG (`PNG:` group), number-like strings |
| orientation | `IFD0:`, any other; 1 to 8 | | HEIC |
| width, height | `File:`, `IFD0:`, `PNG:`, `QuickTime:`, `Track1:`, any other | flick's own PNG IHDR first | PNG, HEIC |
| position | GPS block: Composite if refs, else unsigned raw and a problem | no GPS block: Composite, then `XMP-exif:` | void, no hemisphere, MOV |
| GPS status | `GPS:GPSStatus` | | void |

Every value arrives as a string (`jsonq`) and is converted by flick. Both readers' times go
through `exif_time_local()` and `exif_time_offset()`, positions through `gps_finish()` and
cameras through `exif_camera()`.

**What flick lists**: one walker, `index_list()`, so the directories checked are the
directories listed. Tested: unreadable directory (given and nested), a link to a directory.

The earlier table's other rows (checksum, media type, crate conform, link rule) stand as
verified.

## Code-check round 5 (`review-round5.md`)

Four findings, two inside earlier fixes (round 3's `pick()`, round 1's `exiftool_key()`); all
fixed, each test fails with its bug restored:

- a blank placeholder (a zeroed EXIF date, a whitespace make) in an early group hid a real
  value in a later one: `pick_from()` now skips blanks, using `exif_blank()` for times;
- `exiftool_key()` rewrote `\` to `/` on every platform, so `a\b.png` and `a/b.png` shared a
  key: the rewrite is now Windows-only;
- `file.access()` and `list.files()` can disagree (opendir failing where access says yes, as
  under macOS privacy protection), and `list.files()` returns nothing without a signal: the
  walker now lists with `fs::dir_ls()` and treats its error as a closed directory;
- `Sys.readlink()` is always `""` on Windows: links are found with `fs::is_link()`.

From the enumeration check: orientation is read from IFD0 only (IFD1's is the thumbnail's),
and not given for HEIF or AVIF, whose decoders apply the container's own rotation; ExifTool
is passed `-charset filename=utf8`, since exiftoolr writes its argument file in UTF-8; the
`gone` guard also refuses a path that is now a directory (exiftoolr stops the whole call for
one); and a value ExifTool returns as `base64:` (under exiftoolr's `-b`, for text that is
not UTF-8) is decoded, Latin-1 where not UTF-8, as the JPEG reader does.

## Enumeration, final (2026-11-16)

Built from the code: `exiftool_run()`'s argument vector, exiftoolr 0.2.10's `exif_read()`
source for what it adds and checks, every `pick`/`pick_from`/`one` call in
`R/exiftool_read.R`, and `index_list()`.

**Into ExifTool**, per call:

| what | value | guarded by | tested |
|---|---|---|---|
| file argument | `exiftool_arg()`: absolute, joined to `getwd()` as written, no link resolved | no `\r`/`\n` in that string; file exists and is not a directory | option-like, `#`, line break in the working directory, gone file |
| options | `-n -G1 -a -api structformat=jsonq -charset filename=utf8`, plus exiftoolr's `-j -q -b` | fixed in code | jsonq (number-like make), base64 decode |
| tags | the 13 names in `exiftool_meta()` | read back only through the table below | |
| exiftoolr's own preconditions | `path.expand()`, stop on missing or directory | the `gone` guard mirrors both | gone file |

**Out of ExifTool**: rows matched on `SourceFile` against the argument string,
`exiftool_key()` (separator rewrite on Windows only; tested off Windows), unmatched rows say
"returned nothing". Every value is a string (jsonq), `base64:` decoded, blanks skipped.

| field | groups, in order | fallback | tested |
|---|---|---|---|
| time | `ExifIFD:`, `XMP-exif:`, then any group's `DateTimeOriginal` | `Keys:`, `ItemList:`, `UserData:`, then any group's `CreationDate` | PNG, HEIC, XMP-only, MOV, blank EXIF date |
| offset | `ExifIFD:OffsetTimeOriginal`, only with an ExifIFD time | the offset in the time string | pairing, clash, unreadable offset, blank EXIF date |
| make, model | `IFD0:`, `Keys:`, `QuickTime:`, then any | | PNG group, number-like, blank, base64 |
| orientation | `IFD0:` only; 1 to 8; none for HEIF/AVIF | | thumbnail's, HEIC |
| width, height | `File:`, `IFD0:`, `PNG:`, `QuickTime:`, `Track1:`, then any | flick's PNG IHDR read first | PNG, HEIC |
| position | GPS block: Composite (signed) when refs exist, else unsigned with a problem; no GPS block: Composite, then `XMP-exif:` | | void, no hemisphere, MOV |
| status | `GPS:GPSStatus` | | void |

Both readers share `exif_time_local()`, `exif_time_offset()`, `gps_finish()` and
`exif_camera()`.

**Listing**: one walker; a directory is closed when `fs::dir_ls()` errors; links to
directories found by `fs::is_link()` and not followed; hidden names skipped by `dir_ls(all =
FALSE)`. Tested: closed directory given and nested, a link cycle. Not testable here: Windows
junctions and macOS privacy-protected folders; both rest on fs's documented behaviour.

Each row has a source of truth in the code and a test or a stated reason it has none.

## Code-check round 6 (`review-round6.md`)

One finding, **inside round 5's fix**: the walker asked `fs::dir_ls()` whether a directory
could be listed, then stat'ed each entry with `fs::is_link()` outside the `tryCatch`. A
directory that can be listed but not searched (mode `r--`) lists its names and cannot stat
them, so the whole call aborted (`[EACCES] Failed to stat`), a regression from round 4's
walker. Fixed by reading each entry's type with the listing in one call,
`fs::dir_info()`, inside the `tryCatch`: such a directory is closed and reported. Entries are
sorted by their own type (lstat): regular files and links not leading to a directory are
read; a FIFO, socket or device is not read, since reading a FIFO blocks. Tested with an
`r--` directory and a FIFO; the first test fails with the stat moved back outside.

Enumeration, Listing, revised: one call per directory, `fs::dir_info()`, gives the names
and each entry's type together, so what is checked and what is listed cannot differ; the
directory is closed when that call errors. Round 6 checked every other row of the final
enumeration against the code and probes and found them to hold.
