## Outcome

#7 wrote the `derive` family: `flk_derive_resize()` (resize, and convert through `format`),
`flk_derive_rotate()` (multiples of 90 degrees) and `flk_derive_strip()` (`what = "all"`, or
`"location"`), on a shared harness in `R/derive.R` that makes each copy from the photo's bytes,
stages and reads it back, checks it, and places it through the `organise` family's helpers
unchanged. Each function returns crate `photo_files` rows of the copy with `derived_from` set,
plus `from`, `status` and `detail`; a copy keeps its original's name; nothing is overwritten
unless asked and a photo is never replaced (owner, 2026-11-24). What was learned is mostly about
the boundary with magick and ExifTool, now in `research/exiftool.md` ("Writing") and
`research/dependencies.md` (magick confirmed): a conversion drops metadata (HEIC to JPEG keeps
no EXIF), so it is carried back with ExifTool and written into EXIF, which flick's JPEG reader
reads; magick's PNG of a changed image carries a `tIME` chunk unless excluded; ExifTool will not
delete a TIFF's first IFD; and "a position" could not be held as a list of flick's own. Review
rounds 3, 4 and 5 each found a position under a tag name the list missed (IPTC Extension,
Darwin Core, GeoTIFF), and the owner chose ExifTool's own `Location` group, renaming the option
`what = "location"`. Filed on the way: #24, `flk_index_read()` giving a HEIC's coded size.

## Measurement

- Determinism of output bytes, two encodes 1.1 to 1.5 s apart: JPEG, TIFF, WebP and HEIC
  identical; PNG of a resized image different (a `tIME` chunk), identical with
  `png:exclude-chunk = tIME`. A PNG encoded from bytes without a resize was identical, which is
  why the Plan review's blocker was first not reproduced (wrong turn kept: the probe left out the
  resize the real path makes).
- Metadata through magick: HEIC to JPEG keeps no EXIF; PNG to PNG loses its eXIf; JPEG to PNG
  keeps it. A 32 x 24 magick HEIC indexes as 64 x 64 (#24).
- ExifTool 13.55's tag table, walked for the location check (round 6): 211 writable tags in the
  `Location` group; six writable names the position words reach outside it, none a location;
  read-only tags in 61 tables, each classed in `research/exiftool.md`.
- Review cost: one Plan review and six `/code-check` rounds, each finding real defects; rounds
  2, 4, 5 and 6 found one inside the previous round's fix. Ended on the enumeration above
  (`review-verdict.md`). Suite at the end `[ FAIL 0 | WARN 0 | SKIP 1 | PASS 966 ]`, 0 lints,
  `R CMD check` 0 errors, 0 warnings, 0 notes.

## Owed

- In the private field-reporting package, an issue to turn its metadata remover into a
      forwarder to `flk_derive_strip()` (#3 set this)
- In the storage package, raise removing an original once a kept derived copy is verified
      (by `derived_from` and checksum) as part of its move / verify-before-delete lifecycle

Closed by: the PR for #7
