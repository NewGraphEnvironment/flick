# Code-check review, round 5 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD` (HEAD 0b37b34). I read round 4's fix alone first
(`9b6ba1f..0b37b34`). I ran the probes in a detached worktree of HEAD with `pkgload::load_all()`,
wrote their outputs under R's tempdir, and removed the worktree afterwards. The four derive test
files pass there with `NOT_CRAN=true`: `test-derive.R` 79, `test-flk_derive_resize.R` 105,
`test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 53. None failed, errored or skipped.
ExifTool 13.55, exiftoolr 0.2.10, magick installed.

## Checklist read

- code-check-python.md: read in full. No rule applies, since the diff changes no Python
  logic.
- code-check.md: the prose of every H3 under `## Mechanisms`, without the evidence tables. The
  others (Rules that stand alone, Security, Spreadsheets) from the index only, since none
  touches this diff.
- code-check-r.md, read in full:
  - "`system2(stdout = TRUE)` warns on a non-zero exit…"
  - "`$` on a list partial-matches…": `had$time_offset`, `res$seen`, `res$clash`, `res$note`
    and `carried$failed` were checked, and no sibling key is a prefix of another
  - "`tryCatch()` nests its handlers…"
  - "A `function(...)` mock hides arguments…": the mocks of `strip_args` and
    `exiftool_available` take the real formals
  - Last round's list: "`nzchar(NA)`…", "`paste()` with a zero-length argument…", "`match()`
    treats NA…", "`identical()` on two reader results…"

  The other headings were not read.
- code-check-shell.md: index only. The only shell is the `system2()` in tests. No headings read.
- code-check-spatial.md: index only. No headings read.

## Round 4's fixes

- **`carry_args()`**: probed through `flk_derive_resize()` into the photo's own format and into
  jpeg, png, tiff and webp:
  - **EXIF-only HEIC with S/W refs and `-03:00`**: every copy reads back -33.85 / -70.6,
    `-03:00`, camera, with detail `NA`.
  - **XMP-only PNG with negative lat and lon and `-04:00` inside the time**: the same in all
    five formats.
  - **EXIF and XMP disagreeing**: EXIF's value wins in every copy, which is the reader's own
    preference.
  - **The row's offset edited to differ from the photo's** (`+02:00` against `+01:00`): a
    carried copy gets the row's. `=` overrides the copied tag. An own-format HEIC copy, which
    needed no carry, keeps the photo's. This is not raised: the copy's row reports what the copy
    holds.
  - **Neither GPS source**: no position is written.
  - **Argument injection through `time_offset`**: not possible. exiftoolr's
    `construct_argfile()` rewrites any argument holding `\n` as `#[CSTR]` with the newline
    escaped, so it stays one argument. I probed `\n`, `\r` and `\r\n` carrying `-if system(...)`
    and `-o <path>`. No marker file and no stray output appeared, and each copy read back
    `+01:00`.
  - One case does not hold: Finding 2.
- **`time_offset` among the carried facts**: no row was found that reports it lost wrongly,
  across the cases above, the fixtures, and strip, which has no carry.
- **The position-word deletion and verifier**:
  - For writable names, the deletion now matches the words exactly. The `-listw` test enforces
    that.
  - The read is wider than the deletion only for tags that cannot be deleted by name (153
    read-only names match the words, `GPSHomeLatitude`, `MDItemLatitude`, …). A photo that
    keeps one of those is `failed`, so it fails closed.
  - The words still define both sides. The verifier and the `-listw` test both take their set
    from `strip_position_words`, so neither can see a position whose tag name holds none of
    the words: Finding 1.

## Enumeration

### Round 3 (one row's outcome held in parallel pieces)

| # | place (HEAD lines) | verdict |
|---|---|---|
| 1 | `derive_rows()` pre-loop filters (L184-195) | holds: status and detail only; nothing later reads these rows' target, back or maker |
| 2 | target build (L197-204) | holds: only `ok` rows get a target |
| 3 | grouping (L206-219) | holds: `name_clash` sets status and detail for the group; same bytes sets `lead` and `target` together |
| 4 | `name_copy()` (L236-242) | holds: status, target, back, maker and detail are written together, and `m` is always a placing row |
| 5 | `done` lookup (L245-250) | holds: a member that placed nothing has NA `maker` and is retried |
| 6 | `tryCatch` handler (L252-258) | holds |
| 7 | `res$seen` / `res$clash` (L261-271) | holds |
| 8 | placed branch (L272-279) | holds: note, `back[k] <- list()`, maker, and the three `placed_*` appended at one site |
| 9 | post-loop columns (L282-289) | holds: the same proto on both sides |
| 10 | `derive_place()` `keep` (L296-305) | holds: sum, back and note survive `organise_existing()` |
| 11 | `derive_one()` returns (L311-352) | holds: `carried$failed` returns status and detail only. After a carry, `sum <- back$checksum` is unchecked, but an NA there fails the row in `organise_copy()` |
| 12 | `derive_lost()` / `derive_carry()` name maps | holds: both now derive from the one `derive_said` vector. `derive_had()` columns are a subset of its names |
| 13 | `derive_lost()` NA proxy | the ExifTool branch holds (probed above); the no-ExifTool JPEG branch does not (Finding 3, round 4's 5c) |
| 14 | `strip_args()` / `strip_verify()` | holds for every writable name the words reach; does not hold for a position named without them (Finding 1) |
| 15 | `strip_verify()` on a file ExifTool cannot parse | holds: `exiftool_write()` fails it first |
| 16 | resize/rotate `make()` | holds (unchanged) |
| 17 | `exiftool_write()` | holds (unchanged) |

### Round 4 (one fact described twice)

| # | place | verdict |
|---|---|---|
| 1 | strip position: deletion vs check | partly fixed; **Finding 1** for names without the words |
| 2 | strip all: `-all=` vs the sampled read | holds. The sample is now wider. Fixtures JPEG, PNG and HEIC are all `copied` with no false failure |
| 3 | `said` vs the reverse map | holds: one vector now |
| 4 | `derive_had()` columns vs `said` names | holds: four keys each |
| 5a | no ExifTool, non-JPEG copy | holds |
| 5b | ExifTool, JPEG copy, after the carry | holds: EXIF is written explicitly; probed XMP-only S/W into JPEG |
| 5c | no ExifTool, JPEG copy, the row's facts from XMP | **does not hold** (Finding 3) |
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

### Round 4's fixes, as new places

| place | verdict |
|---|---|
| `strip_position_words` / `strip_position_named` / `-listw` test | holds as an equality over writable names. As a definition of "position" it is one description checked against itself (Finding 1) |
| `strip_not_position` filter in `strip_verify()` (group prefix stripped) | holds |
| `strip_args("position")` | holds for what it names (probed: DwC, DJI and Device positions removed) |
| `carry_args()` hemisphere and values | holds in every source case probed |
| `carry_args()` offset: the row's value vs the copied `OffsetTimeOriginal` | **does not hold** when the row has none (Finding 2) |
| `carry_args()` `=` assignment injection | holds (exiftoolr escapes `\n`; `\r` does not split) |
| `derive_had()` with `time_offset` | holds: no false loss found |

## Findings

- **[severity: bug]** R/flk_derive_strip.R:87-104 and :109-128. `what = "position"` leaves a
  position held under a tag name with none of the four words, and calls the photo `unchanged`.
  - **The two descriptions.** The deletion, the verifier and the `-listw` completeness test
    all take "a position" from one source, `strip_position_words`. So no part of the check can
    see a position tag whose name lacks "gps", "latitude", "longitude" and "coordinat". This is
    round 4's shape again, one axis over: the check and the definition are one fact.
  - **An independent description exists.** ExifTool's own family-2 group `Location`. Its
    writable members that the words miss and that hold coordinates (from `exiftool -listx`,
    13.55):
    - `IFD0:ModelTiePoint` and `IFD0:ModelTransform` (GeoTIFF georeferencing);
    - `XMP-dwc:DCFootprintWKT` (Darwin Core, the schema round 4 targeted);
    - `MIE-UTM:UTMEasting` / `UTMNorthing`;
    - `UserData:LocationInformation` (QuickTime `loci`, lat/lon);
    - plus altitudes (`XMP-drone-dji:AbsoluteAltitude`, `RelativeAltitude`,
      `XMP-Device:EarthPosAltitude`), which the comment at :80-81 counts as part of a position.
  - **Probe** (`flk_derive_strip(flk_index_read(f), to, "position")`):
    - `site_b/no_exif.jpg` given `-XMP-dwc:DCFootprintWKT=POINT(-123.1 49.2)`: `unchanged`,
      "the photo holds no position to remove", and the tag is still in the photo.
    - A magick TIFF of the same photo given `-ModelTiePoint=0 0 0 -123.1 49.2 0`: `unchanged`,
      with `ModelTiePoint` still in place.
  - **Why it matters.** A privacy function fails toward pass. The comment at :66-67 ("a photo
    whose position ExifTool missed is never called unchanged") and the research claim that the
    check is "wider than the deletion" both hold only within the words.
  - **Fix.** Add these names to the deletion. Better, make the verifier read ExifTool's
    `Location` family-2 group (`-Location:all`) as well as the words, so the check comes from a
    description flick did not write. Exclude by an explicit list the place-name and pose tags
    the design keeps (`City`, `LocationCreatedCity`, `CameraPose*`, …), so that anything else
    there fails the row. Walk `-listx` for `g2='Location'` in the test instead of the words.
  - **Rule:** code-check.md "Verification that reads its own output" ; code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** R/derive.R:94 with :96, against R/exiftool_read.R:169-177. A carried copy
  can gain a UTC offset, and so an instant, that the photo's row deliberately does not have.
  - **The two descriptions of one fact.** The reader pairs `OffsetTimeOriginal` only with
    EXIF's `DateTimeOriginal`: "Any other time (XMP's…) carries its own offset in the string or
    none". `carry_args()` promotes XMP's time into EXIF and copies the photo's
    `OffsetTimeOriginal` unconditionally. The row's value replaces it only when the row has one
    (`if (!is.na(offset))`).
  - **Probe.** A PNG holding `XMP-exif:DateTimeOriginal=2021:06:07 08:09:10` with no offset, and
    a stray `EXIF:OffsetTimeOriginal=+05:00`, indexes with `time_offset` NA and `time` NA.
    `flk_derive_resize(x, to, 8, format = "jpeg")` and `format = "tiff"` are each `copied`, with
    detail `NA`. Each copy's row reads `time_offset` `+05:00` and a filled `time`.
  - **Why it matters.** The copy reports an instant the photo's own row refuses to give, so the
    copy no longer "indexes as the same moment". The input is uncommon, which is why this is
    rated fragile.
  - **Fix.** When the row has no offset, delete it in the copy (`-EXIF:OffsetTimeOriginal=`
    with an empty value) rather than copying it. That is, always set EXIF's offset from the row,
    never from the source, and drop `-EXIF:OffsetTimeOriginal<OffsetTimeOriginal`.
  - **Rule:** code-check.md "One fact derived twice"

- **[severity: fragile]** R/derive.R:386-389. Without ExifTool, a JPEG copy that carries the
  photo's metadata in XMP is told it does not carry it. This is round 4's 5c: the fix covered
  only the branch with ExifTool.
  - **Probe.** An XMP-only PNG (time with `-04:00`, S/W position, camera) indexed with ExifTool,
    then `flk_derive_resize(x, to, 8, format = "jpeg")` with `exiftool_available()` mocked FALSE.
    The detail reads "the copy does not carry the photo's time, time offset, position, camera:
    image/jpeg made by magick keeps it only when ExifTool copies it". ExifTool's read of that
    copy shows `XMP-exif:DateTimeOriginal`, `GPSLatitude`, `GPSLongitude` and
    `XMP-tiff:Make`/`Model`, all present.
  - **The proxy.** flick's JPEG reader reads EXIF only, so its NA is "not in EXIF", not "not in
    the copy". The case is reached when rows indexed with ExifTool are derived where it is
    missing, which is narrow.
  - **Fix.** Word this branch by what was read, for example "flick's JPEG reader finds no …
    in the copy's EXIF; it may be held in XMP, which only ExifTool reads". Or give the
    "could not be checked" note whenever the row's facts could have come from XMP.
  - **Rule:** code-check.md "A proxy is not the property"

## Not findings (probed or read, and they hold)

- **No argument injection through `time_offset`**: exiftoolr escapes newlines with `#[CSTR]`,
  and probes with `\n`, `\r` and `\r\n` ran no `-if` expression and wrote no `-o` file.
- **Strip `all` and `position`** on the JPEG, PNG and HEIC fixtures: no false failure from the
  wider read.
- **The `-listw` test** is guarded by `exiftool_here()`, which checks `Sys.which("exiftool")`,
  so the PATH ExifTool it runs exists. It may differ from exiftoolr's configured binary, but that
  only weakens the test, never the code.
- **Public text**: the lines added in 0b37b34 name no private repo, host or local path.
