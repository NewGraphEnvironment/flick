# Task: `flk_derive_*`: resized, converted and metadata-free copies (#7)

**If we do it:** a resized, converted, rotated or metadata-free copy of a photo is written by one function that keeps the photo's shape, writes only where the caller says, and returns a row linking the copy to the photo it came from. **If we never do:** copies go on being squashed to one fixed size, named like their originals, and told apart from them by nothing.

## Context

The `derive` family is the fourth of flick's five (#3). Copies are made today by
`fpr_photo_resize_convert()` (a fixed `1036.8x777.6!` geometry that squashes a portrait; with no
`path` it writes to `/<name>.JPG`), `fpr_photo_resize_batch()` (one directory, no subfolders, the
first failure stops the batch, no result per file, copies keep their original's name),
`fpr_photo_rotate()` (finds the photo by a piece of its name, any angle, `rotated_` prefix), and a
private field-reporting package's metadata remover (ExifTool `-all=`, overwrites the original
in place by default, strips Orientation too so a portrait shows sideways, passes the path to
`system2` unquoted, checks no exit status). This issue writes the replacements: one photo's
row in, one changed copy out, written only into the folder the caller names, returned as rows
that link the copy to its original.

"Waits on" in the body does not block: every function writes where the caller says and
`size` has no default, so the storage convention (where copies live, what size is kept,
whether positions go before storage) is left to that convention. The `index` family it waits
on has shipped.

## Decided at the gate

- **Return shape (owner, 2026-11-24):** each copy is read back after it is written and returned
  as crate `photo_files` rows of the copy (`flk_proto_files()` columns, conformed), with
  `derived_from` = the original's checksum, plus `from`, `status`, `detail`. A row that was not
  written has `checksum` NA, `path` the target (or NA when none could be built), and the reason.
  Measured: `crt_schema_conform()` keeps the extra columns and accepts an NA path.
- **Copy names (owner, 2026-11-24): a copy keeps its original's name** (`<stem>.<ext>`, the
  extension from `format` when converting), flat in `to`, and `derive` takes no naming
  argument. Naming is `organise`'s job: a caller who wants `IMG_0001_1600.JPG` derives, then
  runs `flk_organise_rename(name = c("stem", "size"))`. The use cases are not known yet, and an
  argument can be added later without breaking anyone, where removing one would.
  `derived_from` tells a copy from its original, and `flk_check_duplicates()` already reports
  the pair as `same_name`. A target that is the original itself (`to` the original's folder,
  same format) is refused as `exists`, never overwritten, `overwrite = TRUE` included.
- **The narrower strip removes the location, named `what = "location"` (owner, 2026-11-24,
  asked after review round 5):** every tag in ExifTool's own `Location` group, place names,
  altitude, cell identity and pose included, not a position-only list of flick's own, which
  review rounds 3 to 5 each found short a name.
- **Removing originals to save storage (owner raised, 2026-11-24): not flick's.** flick copies and
  never moves or deletes a photo (owner, 2026-11-16; #6). Deleting an original once a kept copy
  exists is the storage package's move / verify-before-delete / record lifecycle; derive's rows
  (`checksum`, `derived_from`) are what that step verifies against. Owed below: raise it there.
- Mechanism, decided here (`agent-operations.md` §4, mechanism is promoted):
  - Three exports: `flk_derive_resize()` (resize, and convert through `format`),
    `flk_derive_rotate()`, `flk_derive_strip()`. No convert-only function: no old job did it.
  - **magick and exiftoolr both in Suggests**, each checked at call time with a classed abort
    (`flick_error_missing`); examples use `@examplesIf`. ExifTool is already optional the same
    way; a user who only indexes does not install ImageMagick.
  - **Bytes, not paths, cross the library boundary.** The source is read once with `readBin()`,
    its SHA-256 checked against the row (a changed source is `failed`), decoded with
    `magick::image_read(raw)` and encoded with `image_write(path = NULL)`; ExifTool edits an
    ASCII-named copy in `tempdir()` with `-overwrite_original`. No non-ASCII or relative path
    reaches either library, so neither exiftoolr's argument-file injection nor the link pitfall in
    the issue (ExifTool replacing a link rather than writing through) can arise.
  - **Placing a copy reuses #6's harness:** temp file beside the target, checksum verified,
    renamed into place; a regular file there with the same bytes is `present` (magick and
    ExifTool output measured deterministic, so a re-run writes nothing), other bytes are
    `exists` unless `overwrite = TRUE`, and a photo in `x` is never replaced. Two different
    photos given one name (case-folded) are all `name_clash`; one photo's bytes at two paths
    are derived once, the rest `same_bytes`.
  - **Resize and rotate apply the EXIF orientation first** (`image_orient()`, measured: IMG_0001
    32x24 orientation 6 becomes 24x32 upright, tag reset to 1, GPS/time/camera kept). The copy
    is upright in its pixels, so it stays portrait in any format, PNG included. Resize never
    enlarges unless `enlarge = TRUE`; `keep_shape = FALSE` with a box forces the exact size.
  - **Rotate takes multiples of 90 only**, clockwise from the upright view; another angle would
    grow the canvas and invent corner pixels. Rotation re-encodes, which the docs say.
  - **Strip "all" keeps Orientation and the ICC profile** (`-all= -tagsfromfile @ -Orientation
    -ICC_Profile`): they say how to show the pixels, not anything about the photo, and dropping
    Orientation is the old remover's sideways-portrait bug. `what = "position"` removes GPS
    (`-gps:all= -xmp:gps*=`, and QuickTime GPS for HEIC containers if the probe needs it).
    Measured: ExifTool 13.55 edits a `.tmp`-named JPEG by content and is deterministic.
  - **Every copy is verified by reading it back** with flick's own index reader: a stripped copy
    whose position is still there, or a resize whose read-back size is not the asked one, is
    `failed` and removed, not returned as done.

## Phase 1: Shared harness and dependencies

- [x] `DESCRIPTION`: magick to Suggests; `R/derive.R`: `derive_need()` (classed abort naming
      what to install), the target as the original's own name (its extension changed only by a
      conversion), clash grouping by `fold_case()`, `derive_rows()` (validate `x` with
      `check_need()`, run a per-row `make` so one bad photo is a row, stage, read back, place,
      assemble rows); `derive_to()` refuses a missing or unusable `to`
- [x] ~~Generalise `organise_copy()`~~ Corrected while building: each copy is staged in
      `tempdir()` and placed by `organise_place()` / `organise_existing()` as they stand, so the
      `organise` code is unchanged and its harness is reused whole
- [x] `flk_proto_derive()` in `R/derive.R`: `flk_proto_files()` plus `from`, `status`, `detail`
- [x] Refusals tested first (`tests/testthat/test-derive.R`, with a stand-in `make`): no `to` (the old resize wrote to `/`), `to` not a folder, `x` without
      `path`/`checksum`, magick missing (mocked)

## Phase 2: `flk_derive_resize()`

- [x] Tests first (`tests/testthat/test-flk_derive_resize.R`), on `photos_copy()` fixtures:
      portrait IMG_0001 (orientation 6) resized to 16 is 12x16 upright, orientation 1; a box
      keeps shape; `keep_shape = FALSE` forces it; never enlarged by default; `format = "png"`
      gives a png with `.png`; a copy's row carries `derived_from` = the original's checksum and
      keeps time and GPS; `empty.jpg`, `truncated.jpg`, `not_an_image.jpg` are rows with reasons
      while the good files are copied; re-run is `present`; a changed source is `failed`; two
      `IMG_0001.JPG` from different folders are `name_clash`; with
      `to` the original's own folder, the original is `exists` and unchanged, `overwrite = TRUE`
      included; non-ASCII name under
      `local_c_locale()`
- [x] `R/flk_derive_resize.R`: `flk_derive_resize(x, to, size, keep_shape = TRUE, enlarge = FALSE,
      format = NULL, quality = NULL, overwrite = FALSE)`, roxygen with a runnable
      `@examplesIf` example

- [x] From the Plan review (`review-plan.md`): `R/exiftool_write.R` moved here from Phase 4;
      metadata a conversion drops is carried back with ExifTool (`derive_carry()`), tested per
      source format and without ExifTool; size verified from magick's reading of the bytes made,
      not the reader; PNG written without its `tIME` chunk so a re-run is `present`

## Phase 3: `flk_derive_rotate()`

- [x] Tests first: 90 turns IMG_0002 (24x18) to 18x24; IMG_0001 rotated 90 from its upright view;
      180 keeps dimensions; 45 and NA refused; the photo is given by its row's path, never a piece
      of a name
- [x] `R/flk_derive_rotate.R`: `flk_derive_rotate(x, to, angle, format = NULL, quality = NULL,
      overwrite = FALSE)`

## Phase 4: `flk_derive_strip()`

- [x] Tests first (skip without ExifTool, as the index tests do): `what = "position"` on IMG_0001
      reads back with no GPS and its pixels unchanged (`magick::image_compare(metric = "AE")` 0),
      time and camera kept; `what = "all"` reads back with no time, GPS or camera and orientation
      still 6; the original is untouched (checksum before and after); PNG and HEIC fixtures;
      a file named `-Comment=x.jpg` is written only to its own copy
- [x] `R/exiftool_write.R` (landed in Phase 2): the one ExifTool write call (`exiftoolr::exif_call()` on an absolute
      tempdir path, `-charset filename=utf8`), separate so a test can stand in for it
- [x] `R/flk_derive_strip.R`: `flk_derive_strip(x, to, what = c("all", "position"),
      overwrite = FALSE)`

- [x] From the Plan review: XMP-only position tested and read back by ExifTool; `unchanged`
      when a strip changes nothing, decided only after the read-back finds nothing left (a
      stand-in strip that missed an XMP position first came back `unchanged`); ExifTool's
      staged file named by its media type; `-all=` keeps the Adobe segment (probed, no change)

## Phase 5: Docs, research and checks

- [x] `devtools::document()`, `pkgdown::check_pkgdown()` (the Derive section already selects
      `flk_derive_`), `lintr::lint_package()` per-file diff against `origin/main`
- [x] `research/boundary.md`: the three fpr rows and the metadata job point at the new functions,
      with what each old one got wrong and the test that shows it; `research/exiftool.md`: a
      "Writing" section (ExifTool on a tempdir copy, strip args, determinism, Orientation);
      `research/dependencies.md`: magick's verdict moves from provisional to measured
- [x] `CLAUDE.md` Repository Context: `derive` exists; NEWS bullet under the development heading;
      README if it lists families
- [x] Public-text grep from `CLAUDE.md` over the tree

## Owed at the end (reported, done after merge)

- [ ] In the private field-reporting package, an issue to turn its metadata remover into a
      forwarder to `flk_derive_strip()` (#3 set this)
- [ ] In the storage package, raise removing an original once a kept derived copy is verified
      (by `derived_from` and checksum) as part of its move / verify-before-delete lifecycle

## Validation

- [x] Tests pass
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved: each issue test ("a portrait photo keeps its shape", "one unreadable
file among good ones", "no output folder is refused", "a copy's row carries the checksum of its
original", "position removed has none when read back and its pixels are unchanged") is a named
`test_that()` on fixtures from `data-raw/fixtures_make-photos.R`; read-backs go through flick's
own reader, checked against ExifTool's writes; `devtools::test()` and `R CMD check` green; the
`flk_organise_rename` suite unchanged after the shared helper moves.

