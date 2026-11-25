# Code-check review, round 6 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD` (HEAD decbd54). I read round 5's fix (`0b37b34..decbd54`)
first. Probes ran in a detached worktree of HEAD with `pkgload::load_all()`. Outputs went under R's
tempdir or the scratchpad, and the repository's working tree was not touched. The four derive test
files pass in the worktree with `NOT_CRAN=true`: `test-derive.R` 79, `test-flk_derive_resize.R`
112, `test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 57. None failed, errored or skipped.
Versions: ExifTool 13.55 (Homebrew), exiftoolr, magick, terra.

## Checklist read

- code-check-python.md: read in full. No rule applies; the diff changes no Python.
- code-check.md: the prose of every H3 under `## Mechanisms`. These bear on the findings: "A guard's
  scope, escape hatches, and remedies", "A fixture that cannot reach the failure mode", "A proxy is
  not the property", "Verification that reads its own output", and "A guard that fails toward
  pass". The other sections were read from the index only, since none touches this diff.
- code-check-r.md: read by heading.
  - "`[[` on a named ATOMIC vector with an absent key is an error, not `NULL`". `had` is a list,
    so `had[["time_offset"]]` is `NULL` when absent, and exact-matched.
  - "`$` on a list partial-matches…". The partial-matching `had$time_offset` is gone.
  - "`nzchar(NA)` is TRUE…". `strip_verify()` tests `!is.na` first.
  - "`tryCatch()` nests its handlers…".
  - "`system2(stdout = TRUE)` warns on a non-zero exit…", for the `-listw` test.
  - "A `function(...)` mock hides arguments…". The `strip_args` mocks take `what`.
- code-check-shell.md and code-check-spatial.md: index only. The only shell in the change is
  `system2()` in tests, and no spatial code is touched.

## Round 5's fixes, probed

- **`what = "location"` = `-gps:all= -Location:all=`.** I built JPEG, PNG, TIFF and WebP copies of
  `IMG_0001.JPG`, each carrying EXIF time, offset, camera and GPS, plus XMP GPS and
  `XMP-photoshop:City`. I added the HEIC fixture. The location strip copied all five. Each read
  back with `gps_lat` NA and its `time_local`, `time_offset` and `camera` unchanged. Afterwards
  ExifTool reads no `Location:all`, `*GPS*` or `City` tag in any of them.
- **Is "when" or "the camera" in the Location group?** I walked `exiftool -listx` (13.55, every
  table and every tag's effective `g2`).
  - No tag named for a date or time, make, model, serial, lens or owner is in Location. The
    exceptions are `DCGeoreferencedDate` (when the place was georeferenced), GeoTIFF chart dates,
    Kandao/Ricoh sensor `TimeStamp`s and QuickTime `CameraDirection`/`CameraMotion`.
  - `XMP-exif:GPSDateTime` and the EXIF GPS times are family 2 `Time`.
  - So the strip keeps time and camera.
- **The GPS time exclusions.** Every tag named `GPSDateStamp`, `GPSTimeStamp` or `GPSDateTime` in
  any table is family 2 `Time`. So excluding them by name lets no location through.
- **Every tag the words reach outside Location is non-writable** (129 tags). So the `-listw`
  test holds as written. It cannot see the read-only ones, though: Finding 2.
- **`carry_args()` offset.**
  - A row offset of NA deletes EXIF's offset. The new test passes, and the clash and invalid
    cases (both give NA in the row) are deleted the same way.
  - No argument injection: `-o /tmp/x` as the offset stayed one argument, and no file was
    written.
  - Malformed values are a separate defect: Finding 4.
- **No-ExifTool JPEG note.** It now says what was read (the copy's EXIF), and that its XMP is
  read only through ExifTool. This holds.

## Enumeration

### Round 3 (one row's outcome held in parallel pieces)

| # | place (HEAD lines) | verdict |
|---|---|---|
| 1 | `derive_rows()` pre-loop filters (L186-197) | holds (unchanged) |
| 2 | target build (L199-206) | holds (unchanged) |
| 3 | grouping (L208-221) | holds (unchanged) |
| 4 | `name_copy()` (L238-244) | holds (unchanged) |
| 5 | `done` lookup (L247-252) | holds (unchanged) |
| 6 | `tryCatch` handler (L254-260) | holds (unchanged) |
| 7 | `res$seen` / `res$clash` (L263-273) | holds (unchanged) |
| 8 | placed branch (L274-281) | holds (unchanged) |
| 9 | post-loop columns (L284-291) | holds (unchanged) |
| 10 | `derive_place()` `keep` (L298-307) | holds (unchanged) |
| 11 | `derive_one()` returns (L313-353) | holds. `had[["time_offset"]]` is exact, and `NULL` when the column is absent or `carry = FALSE` (`had = list()` gives `lost` of length 0, so no carry) |
| 12 | `derive_lost()` / `derive_carry()` name maps | holds: one `derive_said` vector |
| 13 | `derive_lost()` NA proxy | holds in both branches. The no-ExifTool JPEG note is now worded by what was read |
| 14 | `strip_args()` / `strip_verify()` | holds for every writable Location tag, probed across five formats. Does not hold for TIFF under `all` (Finding 1), nor for read-only tags the words or the group reach in kept or undeleted structures (Findings 2 and 3) |
| 15 | `strip_verify()` on a file ExifTool cannot parse | holds (unchanged) |
| 16 | resize/rotate `make()` | holds (unchanged) |
| 17 | `exiftool_write()` | holds (unchanged). It keeps no ExifTool warning when the status is 0, so a refused assignment (Finding 4) or "Can't delete IFD0 from TIFF" (Finding 1) gives no detail |

### Round 4 (one fact described twice)

| # | place | verdict |
|---|---|---|
| 1 | strip location: deletion vs check | holds for writable tags. Does not hold where the check reads a read-only tag that the deletion cannot or does not reach (ICC colorant coordinates, GeoTIFF keys: Findings 2 and 3) |
| 2 | strip all: `-all=` vs the sampled read | **does not hold for TIFF**: `-all=` cannot delete IFD0 (Finding 1) |
| 3 | `said` vs the reverse map | holds |
| 4 | `derive_had()` columns vs `said` names | holds |
| 5a | no ExifTool, non-JPEG copy | holds |
| 5b | ExifTool, JPEG copy, after the carry | holds |
| 5c | no ExifTool, JPEG copy, the row's facts from XMP | holds now (round 5's Finding 3 fix) |
| 6 | `derive_carry()` "JPEG read by flick" vs `index_fill()` | holds |
| 7 | `derive_format()` set vs its message | holds |
| 8 | `derive_ext()` vs `media_ext()` | holds |
| 9 | `derive_media_type()` vs `media_sniff()` | holds |
| 10 | `media_ext()` `"img"` fallback | holds |
| 11 | `derive_verify()` size | holds |
| 12 | `derive_verify()` media type | holds |
| 13 | sum made vs read-back checksum | holds |
| 14 | `exiftool_write()` regex vs `exiftool_arg()` | holds |
| 15 | `bytes_type()` vs `index_fill()` | holds |
| 16 | `placed_id` vs `sources` | holds |
| 17 | `fold_case()` vs the file system's fold | holds |
| 18 | post-loop columns | holds |

### Round 4's fixes, as round 5 listed them

| place | verdict |
|---|---|
| `strip_position_words` / `-listw` test | replaced. The words now only widen the read. The test now compares the words against ExifTool's Location list, and holds for writable names. The read-only names it cannot see give Finding 2 |
| `strip_not_location` filter (group prefix stripped) | holds. The six names are all non-location in every table |
| `strip_args("location")` | holds (probed on JPEG, PNG, TIFF, WebP, HEIC; DwC, IPTC, photoshop City, ModelTiePoint) |
| `carry_args()` hemisphere and values | holds (unchanged) |
| `carry_args()` offset, row has none | **holds now**: deleted. Residual note below for rows with no `time_offset` column |
| `carry_args()` `=` assignment injection | holds. Probed `-o /tmp/x`: one argument, no file |
| `derive_had()` with `time_offset` | holds |

### Round 5's fixes

| fix | verdict |
|---|---|
| Finding 1: `what = "location"` from ExifTool's `Location` group | holds for what ExifTool can delete by tag. Findings 2 and 3 are read-only tags the read sees and the deletion cannot touch |
| Finding 2: offset only from the row | holds for NA. A malformed row value is Finding 4 |
| Finding 3: no-ExifTool JPEG note | holds |

## Findings

- **[severity: bug]** R/flk_derive_strip.R:149-152 (`strip_args("all")`) with :158-171. On a TIFF,
  `what = "all"` removes nothing in IFD0. The row is then `failed` when the photo names a camera,
  or `copied` with the artist, copyright and description still in the copy.
  - **Cause.** ExifTool will not delete IFD0 from a TIFF under `-all=`: it warns "[minor] Can't
    delete IFD0 from TIFF", and `-q -q` hides the warning. So `Make`, `Model`, `ModifyDate`,
    `Artist`, `Copyright`, `ImageDescription`, `Software`, `ModelTiePoint` and the GeoTIFF keys
    all stay. `-IFD0:all=` does not help either (probed). Deleting a tag by name does work:
    `-IFD0:Make= -IFD0:Model=` removed them.
  - **Probe 1.** A magick TIFF of `IMG_0001.JPG` given its EXIF (`IFD0:Make`/`Model`), then
    `flk_derive_strip(x, to, "all")`: `failed`, "the copy still holds metadata: IFD0:Make,
    IFD0:Model". JPEG, PNG, WebP and HEIC copies of the same photo were `copied`.
  - **Probe 2.** The same TIFF with Make and Model removed, given `Artist`, `Copyright` and
    `ImageDescription`: `copied`, detail NA, and all three are still in the copy.
  - **Why it matters.**
    - The documentation, NEWS and README say `all` removes "every EXIF, XMP, IPTC and PNG text
      tag" but the orientation and colour profile. For a TIFF that is false in both directions.
    - Every camera TIFF fails.
    - A TIFF with no camera but with an author name or description is reported stripped while
      still holding them. That is a privacy function failing toward pass, outside the sampled
      check.
    - TIFF is a format flick reads, and one `flk_derive_resize()` writes. The tests strip only
      JPEG, PNG and HEIC, so no fixture reaches this.
  - **Fix.** For TIFF, add deletions by name of IFD0's descriptive tags after `-all=`: `Make`,
    `Model`, `ModifyDate`, `Artist`, `Copyright`, `ImageDescription`, `Software`, `HostComputer`,
    `DocumentName`, `PageName`, `ModelTiePoint`, `ModelTransform`, `PixelScale`,
    `GeoTiffDirectory`, `GeoTiffDoubleParams`, `GeoTiffAsciiParams`, and the rest that
    `exiftool -listw -IFD0:all` lists, minus the structural ones. Or refuse TIFF in `all` with a
    row that says why. Add a TIFF fixture to the strip test either way.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "A guard that fails toward pass"

- **[severity: fragile]** R/flk_derive_strip.R:159 with :164. The check's `*Coordinat*` read flags
  an ICC profile's colorant table. Both modes keep the ICC profile by design. So any photo whose
  profile carries a `clrt` tag is `failed` in both `all` and `location`, and the message says it
  "still holds a location".
  - **Mechanism.** `ICC-clrt:Colorant1Coordinates`, `Colorant2Coordinates`, … are read-only (the
    PCS coordinates of each colorant), and their names hold "Coordinat". `strip_not_location`
    does not list them.
  - **Why the guard missed it.** The new `-listw` test compares only writable names. Its
    comment says this ensures "the check never flags a tag the deletion was not meant to
    remove", but read-only names are outside what `-listw` lists. Of 129 word-matched tags
    outside the Location group, all are read-only. Most are DICOM, MXF, QuickTime or drone
    streams that a photo does not carry. The ICC colorant table is one a photo does carry, in
    a structure flick keeps on purpose. Kodak's `OmenROICoordinates` (maker notes, a region of
    interest) is another non-location tag of the same kind.
  - **Probe.** I added a 3-colorant `clrt` tag to a display profile and embedded it in
    `IMG_0001.JPG` (`-ICC_Profile<=`). `all`: `failed`, "the copy still holds metadata:
    ICC-clrt:Colorant1Coordinates, …". `location`: `failed`, "the copy still holds a location:
    ICC-clrt:Colorant1Coordinates, …".
  - **Why it matters.** It is not a leak, since it fails closed. But a photo with a CMYK or
    printer profile carrying a colorant table (common in ICC v4 output profiles) can never be
    stripped, and the detail names a location the photo does not hold. `research/exiftool.md` and the
    comment at :133-140 claim the words never flag a tag outside what is removed.
  - **Fix.** Exclude by group: drop `ICC_Profile` family-0 hits (read the check with `-G0:1`, or
    skip `ICC-*` groups), since the profile is kept in both modes. Extend the test to walk
    `-listx` for read-only tags too, at least in groups an image carries (ICC_Profile, EXIF,
    XMP, MakerNotes).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" ; code-check.md "Verification that reads its own output"

- **[severity: fragile]** R/flk_derive_strip.R:152 against :159. In `location` mode, a GeoTIFF's
  keys are read as a location but never deleted, so every GeoTIFF is `failed`. The documentation
  names "GeoTIFF's tie points" as removed.
  - **Mechanism.** The `GeoTiff:*` tags (`ProjectedCSType`, `GTModelType`, `GTCitation`, …) are
    family 2 `Location`, so `strip_verify()` reads them. They are read-only, and decoded from
    `IFD0:GeoTiffDirectory`, `GeoTiffDoubleParams` and `GeoTiffAsciiParams`, which are family 2
    `Image`. So `-Location:all=` deletes `ModelTiePoint` but not the directory the keys come
    from. The test TIFF has a tie point and no key directory, so it passes.
  - **Probe.** A terra-written 8x8 RGB GeoTIFF in EPSG:3005 gives these results.
    - `location`: `failed`, "the copy still holds a location: GeoTiff:GTCitation, GTModelType,
      GTRasterType, GeoTiffVersion, GeogAngularUnits, GeogCitation, ProjLinearUnits,
      ProjectedCSType".
    - `all`: `failed`, the same plus `IFD0:ModelTiePoint`. That is Finding 1.
  - **Why it matters.** It fails closed, but a georeferenced TIFF can never be stripped in
    either mode, against the documented claim. ExifTool can delete the three source tags by
    name, so this is not the accepted "unwritable maker notes" case.
  - **Fix.** Add `-GeoTiffDirectory= -GeoTiffDoubleParams= -GeoTiffAsciiParams=` (and
    `-PixelScale=`) to `strip_args("location")`. Add a GeoTIFF with keys to the test fixture.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "One fact derived twice"

- **[severity: fragile]** R/derive.R:98, R/derive.R:345. A caller's `time_offset` reaches ExifTool
  unvalidated. Depending on the value, ExifTool writes it malformed, silently rewrites it, or
  keeps the photo's own offset, against the comment's "the offset is the row's".
  - **Probe.** The HEIC fixture was resized into a JPEG with the row's `time_offset` replaced.
    All copies were `copied`.

    | row's value | copy's EXIF offset | copy's row | detail |
    |---|---|---|---|
    | `+99:99` | `+99:99`, written malformed | NA | "ExifTool could not write it", though it did |
    | `-o /tmp/x` | `-08:00`, the photo's own | `-08:00` | NA, while the row said otherwise |
    | `+05:00 extra` | `+05:00`, trailing text dropped | `+05:00` | NA |
    | `Z` | `+00:00` | `+00:00` | NA |
    | `+5:30` | `+05:30` | `+05:30` | NA |
    | `""` | deleted | NA | "could not write it" |

    In the `-o /tmp/x` row, the photo's own offset stayed because ExifTool refused the value
    and the `-all:all` copy kept the photo's.
  - **Why it matters.** `flk_index_read()` never yields such values (`exif_time_offset()` keeps
    only `[+-]HH:MM` with hours up to 14). Only an edited row reaches this, which is why it is
    fragile.
    - One harm is that a copy can hold a malformed `OffsetTimeOriginal` that other software
      reads.
    - The other is that a copy can keep an instant the caller's row tried to change or remove,
      with no detail saying so. `exiftool_write()` drops ExifTool's warning when the exit status
      is 0.
  - **Fix.** Pass `had$time_offset` through `exif_time_offset()` before `carry_args()`. Treat an
    invalid value as NA (delete), or fail the row naming the value.
  - **Rule:** code-check.md "A guard that fails toward pass"

## Notes (not findings)

- **Rows with no `time_offset` column** (offset `NULL`): the photo's own `OffsetTimeOriginal`
  rides in through `-all:all` and pairs with an XMP time promoted into EXIF. So round 5's
  Finding 2 case still occurs for a caller who dropped the column. The comment at derive.R:97
  says so on purpose, and the photo's row then states no offset to contradict.
- **Maker-note members of the Location group** are permanent in ExifTool (Writer.pl: a
  MakerNotes tag is `Permanent` unless marked otherwise), so `-Location:all=` cannot delete them,
  and the row is `failed` by the accepted decision. Two consequences are worth the owner knowing:
  - Nikon's `LocationInfo` (`LocationInfoVersion` "0100", `TextEncoding`, `POILevel` 0, often
    with an empty `Location`) is counted as "a location" though it holds none. Where a Nikon
    writes that block, its JPEGs will be `failed`.
  - Samsung's trailer `MCCData` (group 0 MakerNotes), which ExifTool can remove only with the
    whole trailer, does the same to Samsung phone photos that carry it.

  Neither was probed on a real file; both come from ExifTool's tables.
- **Public text**: the lines added in decbd54 name no private repo, host or local path.
