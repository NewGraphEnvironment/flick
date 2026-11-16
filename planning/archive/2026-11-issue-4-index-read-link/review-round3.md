# Code-check round 3: #4 (`flk_index_read()`, `flk_index_link()`)

Diff: `git diff a0a40ea...HEAD` at 890d8ee. Probes were run in a detached worktree under
`$TMPDIR` (since removed) against copies of the fixtures plus files made with ExifTool 13.55;
exiftoolr 0.2.10, crate 0.17.0.

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`. The 24 other H3s were not read.
- code-check-r.md: 18 read: `system2(stdout = TRUE)` warns…; `match()` treats NA…;
  `tryCatch(warning = )` DISCARDS…; `data.frame()` recycles…; `ifelse()` with an all-NA test…;
  `readBin(size = 4)`…; as.POSIXct on character infers ONE format…; `sort()` and `order()`
  collate…; A `function(...)` mock hides…; Cross-function consistency…; `$` on a list
  partial-matches…; Under `R CMD check`…; A `pkg::` call in a test…; `R CMD build` ships every
  top-level directory…; Tests that silently do not run; `nzchar(NA)`…; `tempfile()` lives…;
  A `data-raw/` script must load the source tree…. 104 not read.
- code-check-shell.md: 2 read (`cmd dir/*` dies on ARG_MAX…; Quoting). 70 not read.
- code-check-spatial.md: 3 read (An offset regex must be anchored…; A reader that accepts a UTC
  offset may not be applying it; Negative coordinates get parsed as CLI options). 91 not read.

## Mechanism

Rounds 1 and 2 share one assumption: **one fact passes between two pieces of code, and each
side was written as though the other read it the same way.** The path as flick writes it and as
ExifTool returns it (`~`); the types `read_ifd()` keeps and the types `pointer()` accepts; "cut
short" before or after the frame; the checksum as a photo's identity and the checksum every
empty file shares; the tree as `list.files()` reports it and the tree on disk.

The diff hands the same facts across three boundaries. Where each one goes:

1. **flick's path into ExifTool's argument file.** Round 1 fixed the return direction
   (`SourceFile` against `path`). The outbound direction was never checked: exiftoolr writes
   each path as one line of an `-@` argument file, and ExifTool reads a line starting with `-`
   as an option and one starting with `#` as a comment. **Bug, finding 1.**
2. **Two readers of one set of EXIF fields into one table.** `jpeg_meta()`/`tiff_tags()` and
   `exiftool_meta()` fill the same columns. The JPEG reader gained guards the ExifTool reader
   does not have. **Bug, findings 2 and 3.** Smaller divergences, same cause, no finding: the
   JPEG reader takes orientation only as SHORT and GPS only as RATIONAL, and ignores XMP;
   ExifTool takes all of these. These are rare in real files.
3. **ExifTool's time string into `exif_time_local()`.** The parser keeps the
   `YYYY:MM:DD HH:MM:SS` prefix and drops whatever follows, on the assumption that only
   subseconds follow. An offset can follow too. **Bug, finding 3.**

Places checked that hold:
- `index_list()`: the set of directories checked for access (`list.dirs()` with the hidden
  filter) against the set `list.files(all.files = FALSE)` walks. Probed with a hidden
  directory, a symlinked directory and a dangling symlink; both sides skip hidden directories
  and follow symlinks. Agree.
- `exiftool_key()` is applied on both sides of the match. `q//`, `./q`, `q/./x`, NFD and NFC
  `café`, and a name with a trailing space all matched through real ExifTool. Agree.
- The `photo_files` and `photo_links` schemas (crate main) against `flk_proto_*()`: types,
  `time_offset` `±HH:MM` with no `Z`, the GPS ranges both readers enforce, and the link key
  `(checksum, project, site, view)` deduplicated on `(checksum, site, view)` under one project.
  Agree.
- `media_sniff()` against `flk_index_link()`'s test for a readable photo (`media_type` not NA).
  Agree.
- exiftoolr's empty-output path (`warning()` and `NULL`) reaches `match()` as zero rows, and
  every row gets "ExifTool returned nothing". Handled. The unclassed exiftoolr warning still
  reaches the caller (seen in probe 1). Cosmetic, so no finding.

## Findings

- **[severity: security]** R/exiftool_read.R:259-260, called from R/flk_index_read.R:188. A
  path that starts with `-` reaches ExifTool as an option. Such a path is a relative file or
  directory given bare, as in `flk_index_read(list.files(pattern = "png$"))` run in the
  photos' folder. exiftoolr passes paths through an `-@` argument file, and ExifTool parses
  each line of it as a command-line argument. A file named `-Comment=pwn` given with
  `photo.png` turned the read into a write: `photo.png`'s MD5 changed from `21e6247b…` to
  `6976ddd3…`, ExifTool left `photo.png_original` beside it, `Comment` now reads `pwn`, and both
  rows report "ExifTool returned nothing". So an index read rewrote the user's original. A path
  starting with `#` is read as a comment and silently skipped (`#top.png` gave "returned
  nothing"). The listing path is not affected, because it always prefixes the directory given;
  files given by path, or a directory given as `-x`, are. One fix: pass ExifTool `./<path>` for
  every path that does not start with `/` or `~`, and match `SourceFile` back by that call
  path's position, not by flick's spelling. Add a test with a dash-named file beside a photo
  whose bytes must not change.
  - **Rule:** none. The closest is code-check-spatial.md "Negative coordinates get parsed as
    CLI options — every BC bbox hits this": the same leading-`-` misparse, but a coordinate
    rule, so it is not cited as an instance.

- **[severity: bug]** R/exiftool_read.R:280-310 against R/jpeg_exif.R:411-429. The ExifTool
  reader does not apply the JPEG reader's GPS guards, so the same metadata gives a different row
  depending on the container. The JPEG reader refuses a fix whose `GPSStatus` is `V` (void).
  `exiftool_meta()` neither requests nor checks `GPSStatus`. Measured: the HEIC fixture with
  `-GPSStatus#=V` returns `49.2827, -123.1207` and no problem, while the JPEG fixture with the
  same edit returns NA and "the GPS fix is marked void". A camera that writes its last known
  position with status V therefore gets a position from a HEIC, TIFF or PNG, though flick refuses
  it from a JPEG. The no-hemisphere guard also goes one way. With `GPSLatitudeRef` and
  `GPSLongitudeRef` cleared, the JPEG says "the GPS position has no hemisphere", while the HEIC
  gives NA and no problem at all (Composite:GPSLatitude needs the ref and quietly produces
  nothing). Request `GPSStatus`, `GPSLatitudeRef` and `GPSLongitudeRef` (or the raw
  `GPS:GPSLatitude`) and apply the same three checks in one shared helper both readers call.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness" ;
    code-check-r.md "Cross-function consistency for label/string normalization"

- **[severity: bug]** R/exif_time.R:192-193, reached through R/exiftool_read.R:297. An offset
  written inside the time string is silently discarded. `exif_time_local()` keeps the
  `YYYY:MM:DD HH:MM:SS` prefix and drops the rest with `".*$"`, which was meant for subseconds.
  ExifTool returns an XMP `DateTimeOriginal` with its offset attached. Measured: a PNG holding
  only `XMP-exif:DateTimeOriginal = 2021:06:07 08:09:10-07:00` gives
  `time_local = 2021-06-07T08:09:10`, `time_offset = NA`, `time = NA` and `problem = NA`. The
  file gives an offset, which is lost with no word. crate's schema reads a missing
  `time_offset` as "The camera recorded no offset", so the stored row now states something false
  about the file. The same holds for a trailing `Z`, and for `08:09:10.123-07:00`. Parse a
  trailing `(\.[0-9]+)?([+-][0-9]{2}:[0-9]{2}|Z)?$`, anchored after the time. Use the embedded
  offset when `OffsetTimeOriginal` is absent, and raise a problem when the two disagree. Refuse
  any other trailing text, rather than dropping it.
  - **Rule:** code-check-spatial.md "A reader that accepts a UTC offset may not be applying it"

/Users/airvine/Projects/repo/flick-4/planning/active/review-round3.md
