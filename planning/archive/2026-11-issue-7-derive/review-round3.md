# Code-check review, round 3 (#7, branch `7-flk-derive-resized-converted-and-metadat`)

Diff reviewed: `git diff 56a651b...HEAD` (HEAD 03edc4f). I ran the probes in a detached worktree
of HEAD with `pkgload::load_all()`, wrote their outputs under R's tempdir, and removed the
worktree afterwards. The four derive test files pass there with `NOT_CRAN=true`: `test-derive.R`
79, `test-flk_derive_resize.R` 92, `test-flk_derive_rotate.R` 24, `test-flk_derive_strip.R` 43.
None failed, errored or skipped. ExifTool 13.55, with magick and exiftoolr installed.

## Checklist read

- code-check-python.md: in full. No rule applies, because `data-raw/dependencies_tables.py` only
  changes two string literals.
- code-check.md: the prose of every H3 under `## Mechanisms` (tables and evidence skipped). For
  "Rules that stand alone", Security and Spreadsheets I read the index only; none of them touches
  this diff.
- code-check-r.md: read in full:
  - "`$` on a list partial-matches…": every `res$`, `made$` and `carried$` key was checked, and no
    key is a prefix of another.
  - "`tryCatch()` nests its handlers…"
  - "`normalizePath()` renames through a symlink…"
  - "`ifelse()` with an all-NA test…"
  - "Cross-function consistency for label/string normalization"
  - "`system2(stdout = TRUE)` warns on a non-zero exit…"
  - "`tryCatch(warning = )` DISCARDS the value…"

  About 150 headings not read.
- code-check-shell.md: index only, since the diff has no shell. All headings not read.
- code-check-spatial.md: index only, since no raster or vector is written. All headings not read.

## Mechanism

**One row's outcome is one record, but the harness holds it in several hand-synchronised
pieces.** The record is the status, detail, target path, read-back row and the row that made the
copy. It is held in parallel per-row vectors (`status`, `detail`, `target`, `back`, `lead`,
`maker`, and the `placed_*` registry) and in a per-call result list (`res`).

- **The vectors** are written at more than one site: the pre-loop filters, the grouping,
  `name_copy()`, and the post-`res` branch.
- **The result list** is rebuilt by more than one helper: `derive_one()`, `derive_place()` and
  `organise_existing()`.

Each write site has to update every field. Each helper that rebuilds a result has to carry every
field the consumer reads. Every round 1 and round 2 defect was one site updating a subset:

- `target` was not rewritten for a case-fold follower;
- `back` was not set on the Unicode branch;
- `note` was not carried through `organise_existing()`;
- `[[<-` with `NULL` deleted a `back` slot, so `back` fell out of step with the other vectors.

The same shape one step out is two descriptions of one fact kept in step by hand. The read-back
row stands in for the file, and `strip_args()` and `strip_verify()` are two lists of where a
position lives. Both findings below are that shape.

The places this mechanism reaches, with a verdict for each:

| place | what must stay aligned | verdict |
|---|---|---|
| `derive_rows()` pre-loop filters (L164-175) | status and detail only; target stays NA, back NULL, maker NA | holds: neither the loop nor the post-loop reads these rows |
| target build (L178-184) | only `ok` rows get a target | holds |
| grouping (L189-199) | `name_clash` sets status and detail for the whole group and keeps target ("would have gone"); same bytes sets `lead` and `target` together | holds |
| `name_copy()` (L216-222) | status, target, back, maker and detail written together; `from` and `derived_from` stay the row's own | holds: `m` is always a placing row (`maker[done[1]]` or `placed_row[seen]`), so `back[m]` is never NULL, and `back[k] <<- back[m]` keeps the slot |
| `done` lookup (L225-229) | an earlier member that placed nothing has NA `maker` and is retried | holds (probed: a lead whose file changed is `failed`, and its follower is `copied` and its own) |
| `tryCatch` handler (L232-238) | an error becomes status plus detail | holds |
| `res$seen` / `res$clash` (L241-251) | detail rebuilt from `placed_row` | holds |
| placed branch (L252-259) | note, `back[k] <- list(res$back)` (keeps the slot), maker; `placed_id`, `placed_sum` and `placed_row` appended at one site, one element each | holds |
| post-loop (L262-268) | `cols` from `flk_proto_files()`, `back` from `flk_index_read()` (the same proto) | holds |
| `derive_place()` (L276-285) | `keep` carries sum, back and note through `organise_existing()`; `same_bytes`/`name_clash` carry no back and are not read for one | holds |
| `derive_one()` (L291-331) | early returns carry status and detail only; only the placement path can produce `copied`, `present`, `overwritten` or `file_seen`, and it appends staged, sum, back and note | holds. After a carry, `sum <- back$checksum` comes from a re-read that is not itself checked, but an NA there makes `organise_copy()` fail the row, so it cannot pass |
| `derive_lost()` / `derive_carry()` name maps | `said` and the reverse `c(time = "time_local", …)` are inverses | holds |
| `derive_lost()` (L341-345) | "the read-back row has NA" is taken as "the copy lacks it" | **does not hold** (Finding 1) |
| `strip_args()` / `strip_verify()` | the deleter and its verifier name the same `GPS*` prefix | **does not hold** (Finding 2) |
| `strip_verify()` on a file ExifTool reads but cannot parse | returns NULL ("clean"); probed on a corrupt JPEG | holds by construction: `exiftool_write()` parses the same bytes first, fails, and the row is `failed` before verify runs |
| resize/rotate `make()` | `bytes` and `verify` are built from one `out` and one `dims` | holds |
| `exiftool_write()` | value kept (warning muffled, not handled); status read from `attr(res, "status")` | holds |

The full fixture set was probed through `flk_derive_resize(format = "jpeg")` twice. Every
`copied`/`present`/`same_bytes` row's `checksum` equals the SHA-256 of the file at its `path`, and
the second run is all `present`.

## Findings

- **[severity: bug]** R/derive.R:321-327 with :341-345 and :352-356. Without ExifTool, a copy
  that does carry the photo's metadata is reported as not carrying it.
  - **The proxy:** `derive_lost()` reads "lost" from the read-back row. But `flk_index_read()`
    reads a PNG, TIFF or WebP's metadata only through ExifTool. Without ExifTool the read-back's
    `time_local`, `gps_lat` and `camera` are NA because they were **not read**, not because they
    are absent. The read-back's own `problem` says so ("metadata not read: image/png is read
    through ExifTool").
  - **Probe** (`exiftool_available()` stubbed FALSE, `site_a/IMG_0001.JPG` and `IMG_0002.JPG`
    resized with `format = "png"`, `"webp"` and `"tiff"`):
    - every row's detail reads "the copy does not carry the photo's time, position, camera:
      image/png made by magick keeps it only when ExifTool copies it…";
    - ExifTool's own read of the PNG and WebP copies finds `ExifIFD:DateTimeOriginal`,
      `IFD0:Model` and `GPS:GPSLatitude`, all present, because magick kept the EXIF;
    - only the TIFF copies really lack them.
  - **Why it matters:** this is exactly the user the note is written for. Someone without
    ExifTool indexes JPEGs with flick's own reader, so `had` is full, then converts them. They
    are told the time and position were lost when they were not, which invites them to redo or
    throw away good copies. The roxygen's "nothing is guessed" fails here.
  - **Fix:** keep "unread" as a third state. Where the read-back's `problem` says its metadata was
    not read, say the copy's metadata could not be checked, not that it is missing.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A guard that fails toward pass"

- **[severity: bug]** R/flk_derive_strip.R:339-344 and :348-364. `what = "position"` leaves a
  position held in XMP's IPTC Extension location structures, and calls the photo `unchanged`.
  - **The two lists:** `strip_args()` deletes `-gps:all=` and `-xmp:gps*=`, which matches only
    XMP tags whose **names start** with `GPS`. `strip_verify()` checks the same prefix, `GPS*`.
    `XMP-iptcExt:LocationCreatedGPSLatitude` / `…GPSLongitude` and `LocationShownGPS*` hold a
    position under names that do not start with GPS. Photo-management tools write these
    structures. Because the verifier asks the same question as the deleter, it cannot see what
    the deleter missed.
  - **Probe:** `site_b/no_exif.jpg` given `LocationCreatedGPSLatitude=54.39`,
    `LocationCreatedGPSLongitude=-127.1` and `LocationShownGPSLatitude=54.39`, then
    `flk_derive_strip(x, to, "position")`. The result is status `unchanged`, detail "the photo
    holds no position to remove", and no copy is written. Running the same two arguments
    directly through ExifTool leaves all three tags in place.
  - **What it contradicts:**
    - the comment at L322-323: "so a photo whose position ExifTool missed is never called
      unchanged";
    - the roxygen: "removes only the position, from every group it can be held in (EXIF's GPS and
      XMP's)";
    - NEWS: "from EXIF and XMP alike".

    For a function whose job is privacy, this fails toward pass. (`what = "all"` is not affected,
    since `-all=` removes all XMP.)
  - **Fix:** `-xmp:*gps*=`, measured on ExifTool 13.55 to remove all three tags. Make the
    verifier ask a wider question than the deleter (for example `*GPS*` across all groups), so
    that a miss shows as `failed`. Add a fixture holding a position in an IPTC Extension
    location.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "Verification that reads its own output"

## Not findings (probed or read, and they hold)

- Round 2's three fixes:
  - a lead that places nothing leaves its followers' `back` slots intact;
  - a Unicode-resolved name is followed by `maker`, so followers name the copy that was written;
  - a follower is tried itself when every earlier member placed nothing.
- Carrying works for HEIC, PNG, TIFF and WebP output with ExifTool: time, position and camera
  read back, orientation is 1 or absent, and a second run is `present` in every format.
- `strip(what = "all")` on JPEG, PNG and HEIC leaves only orientation, `YCbCrPositioning` and the
  HEIC container's own structure.
- The copies keep the original's `ExifIFD:ExifImageWidth`/`Height` (32 x 24 on a 6 x 8 copy).
  magick keeps the EXIF block as it was, and `research/boundary.md` already says a resize leaves
  that metadata unchanged. flick's own width and height come from the image frame, so this is not
  a finding.
- Public text: the added lines name no private repo, host or local path.
