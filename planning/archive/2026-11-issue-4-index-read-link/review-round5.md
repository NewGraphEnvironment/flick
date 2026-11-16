# Code-check round 5 (review of 8d766cd)

## Checklist read

- code-check.md, `## Mechanisms`: every H3's prose, closest here "A proxy is not the
  property", "Zero-length, empty, and unset are three different things", "Serialization
  loses meaning silently", "One fact derived twice", "A guard's scope, escape hatches, and
  remedies".
- code-check-r.md: "`nzchar(NA)` is TRUE", "`match()` treats NA as a matchable VALUE",
  "`normalizePath()` renames through a symlink", "`fs::dir_ls(glob = )` matches the FULL
  path", "`system2(stdout = TRUE)` warns on a non-zero exit".
- code-check-shell.md: nothing a heading names is used by this diff beyond the above.
- code-check-spatial.md, code-check-python.md: read; no section applies.

Probes ran in a detached worktree under `$TMPDIR` (ExifTool 13.55, exiftoolr 0.2.10, R 4.5,
macOS). The test file passes there (45 expectations, 1 skip).

## Findings

- **[severity: bug]** R/exiftool_read.R:98 (`pick_from()`), used at 111-115 — a blank
  placeholder in the first group wins over a real value in a later one. `fill` treats any
  non-NA, non-empty string as present, so EXIF's `0000:00:00 00:00:00` (or the spaces-and-colons
  form) in `ExifIFD:DateTimeOriginal` is taken, which stops `XMP-exif:DateTimeOriginal`
  and a video's `CreationDate` from being read. `exif_time_local()` then reads it as blank,
  so the row has no time and **no problem**. Reproduced: a PNG with
  `ExifIFD:DateTimeOriginal = 0000:00:00 00:00:00`, `ExifIFD:OffsetTimeOriginal = +02:00`
  and `XMP-exif:DateTimeOriginal = 2021:06:07 08:09:10-07:00` gives `time_local NA`,
  `time_offset +02:00`, `time NA`, `problem NA`. Because `taken$group` is `ExifIFD`, the EXIF
  offset is also paired with that missing time. The same applies to make and model: a
  whitespace-only `IFD0:Make` hides a real value in a later group, and `exif_camera()` then
  trims it to NA. This is the fact-across-a-boundary mechanism again: `pick_from()` decides
  presence by `nzchar()`, and the time reader decides it by `exif_blank()`. The fix is for
  `pick_from()` to skip what the consumer counts as blank: `exif_blank()` for times, and
  `trimws()` for text.
  - **Rule:** code-check.md "A proxy is not the property" (and code-check-r.md "`nzchar(NA)` is TRUE", same family: a presence test that is not the consumer's)

- **[severity: bug]** R/exiftool_read.R:44 and 81 (`exiftool_key()`, the `match()`) — on
  macOS and Linux, `\` is a legal character in a file name, but `exiftool_key()` rewrites it
  to `/` on both sides of the match. So `a\b.png` and `a/b.png` get the same key, `match()`
  returns the first `SourceFile` row for both, and one file silently carries the other's
  metadata. Reproduced: `./a/b.png` (Model SLASH) and `./a\b.png` (Model BACKSLASH) both
  come back with camera `SLASH`, and neither row has a problem. Normalise separators only on
  Windows (`if (.Platform$OS.type == "windows")`), or match by position: exiftoolr returns
  one row per file it read, and the `SourceFile` check then only confirms each one.
  - **Rule:** code-check.md "One fact derived twice"

- **[severity: fragile]** R/flk_index_read.R:262-266 — whether a directory is closed is
  decided by `file.access()`, which is `access(2)`, but the listing is done by
  `list.files()`, which is `opendir(2)`, and R's `list_files` returns `character(0)` without
  any signal when `opendir` fails. Where the two disagree, the directory is silently listed
  as empty and no `flick_unlisted` warning is raised, which is the round-4 guarantee. That
  happens with macOS privacy protection (TCC) on Desktop, Documents, Downloads and removable
  volumes, which this repo's CLAUDE.md already names as unreadable to some processes, and
  with root-squashed network mounts. Not reproduced here: the probe of a TCC-protected
  directory was refused. The claim rests on R's `list_files` source and the known
  `access()`/TCC split. `fs::dir_ls(d, all = TRUE)` raises on an `opendir` failure; catching
  that error would make the listing and the check one fact (fs is already imported).
  - **Rule:** code-check.md "One fact derived twice"

- **[severity: fragile]** R/flk_index_read.R:270 — `Sys.readlink()` "is not implemented on
  Windows" (its help page) and returns `""` there. So on Windows a symbolic link or junction
  to a directory counts as an ordinary directory and is followed, and a link back to an
  ancestor recurses until R's stack overflows. That is the cycle round 4's walker was written
  to stop. `fs::file_info(full, follow = FALSE)$type == "symlink"` sees links (and, through
  libuv, junctions) on every platform. CI runs Linux only, so nothing catches this.
  - **Rule:** code-check.md "A proxy is not the property"

## Enumeration check

The section "Enumeration, revised after round 4" is not complete. What is missing or wrongly
judged:

1. **`SourceFile`, the field flick matches rows by, is not listed** among the fields taken
   back. Its verdict is the backslash collision above.
2. **"read from, in order" is wrong for time, make and model.** The order holds only for a
   value that is NA or `""`. A blank placeholder (zeros, spaces) in an earlier group wins, so
   the later groups are never read (finding 1). The offset row's "only with an ExifIFD time"
   also pairs the offset with a blank ExifIFD time, which leaves a `time_offset` and no time.
3. **The CreationDate row leaves out "any other group"**, which `pick_from()` appends after
   `Keys`, `ItemList` and `UserData`.
4. **What flick hands ExifTool is more than the path string.** It also hands the options
   (`-n -G1 -a -api structformat=jsonq`, plus exiftoolr's own `-n -j -q -b`, and `-q` for
   `quiet`), the tag names, and the argfile's encoding: exiftoolr writes UTF-8, and ExifTool
   on Windows reads file names in the system code page unless `-charset filename=utf8` is
   given. exiftoolr also `path.expand()`s every path and stops the whole call for any path
   that is missing **or is a directory**. The listing keeps directories out today, but the
   guard (`gone`) checks only `file.exists()`. A non-ASCII path on Windows comes back as "ExifTool
   returned nothing", so it is reported, not silent, but it is not in the list.
5. **Orientation's verdict ("HEIC tested") misses the container's own rotation.** In a HEIC
   or AVIF, the transform a decoder applies is the `irot`/`imir` box, which ExifTool reports
   as `QuickTime:Rotation` and flick does not read. EXIF Orientation is extra and must not be
   applied again. Reproduced: `heif-enc` from a JPEG with Orientation 6 wrote
   `QuickTime:Rotation 3` and kept `IFD0:Orientation 6`, so flick reports 6, and a consumer
   that rotates libheif's or ImageMagick's decoded pixels by it rotates twice.
   `File:ImageWidth`/`ImageHeight` are `ispe`, from before `irot`. Also, "any other group"
   for Orientation can reach `IFD1:Orientation`, which belongs to the thumbnail.
6. **"What flick lists … the directories checked are the directories listed"** holds only
   where `access()` and `opendir()` agree (finding 3), and only where `Sys.readlink()`
   works (finding 4). Neither condition is stated.
