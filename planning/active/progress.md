# Progress — `flk_derive_*`: resized, converted and metadata-free copies (#7)

## Session 2026-11-24

- Plan-mode exploration — phases approved by user
- Created branch `7-flk-derive-resized-converted-and-metadat` off origin/main
- Scaffolded PWF baseline from issue #7 with approved phases
- Next: start Phase 1

## Phase 1, 2026-11-24

- Completed: `R/derive.R` harness (`derive_rows()`, `derive_one()`, `derive_to()`,
  `derive_need()`, `flk_proto_derive()`), magick in Suggests, `test-derive.R` (54 expectations,
  green). Two guards proven by mutation: dropping the source-checksum check fails "a photo
  changed since it was indexed"; dropping the source list fails "a copy never replaces its
  original".
- Plan corrected: `organise_copy()` is not generalised. Each copy is staged in `tempdir()` and
  placed by `organise_place()` / `organise_existing()` unchanged.
- Next: Phase 2, `flk_derive_resize()`

## Phase 2, 2026-11-24

- Completed: `flk_derive_resize()` and its tests; `R/exiftool_write.R`; the metadata carry.
- Plan review returned (`review-plan.md`). Probed: a conversion drops metadata (HEIC to JPEG
  keeps no EXIF; PNG to PNG loses eXIf), so it is carried back with ExifTool; PNG output of a
  resized image holds a `tIME` chunk, so a re-run was `exists`, fixed with
  `png:exclude-chunk = tIME` (the reviewer's blocker, first not reproduced by a probe without a
  resize); a magick HEIC of 32 x 24 indexes as 64 x 64, a reader defect filed separately.
- Guards proven by mutation: no carry fails both carry tests; the PNG re-run test failed before
  the define.
- Next: Phase 3, `flk_derive_rotate()`

## Phase 3, 2026-11-24

- Completed: `flk_derive_rotate()` on the shared harness and encoder; tests compare a PNG copy's
  pixels exactly with magick's own turn of the upright photo.
- Filed #24: `flk_index_read()` gives a HEIC's coded size (`ispe`), not its clean aperture.
- Next: Phase 4, `flk_derive_strip()`

## Phase 4, 2026-11-24

- Completed: `flk_derive_strip()` (`what = "all"` keeps Orientation and ICC profile;
  `"position"` removes EXIF GPS and XMP GPS), `unchanged` status in the harness. Full suite
  `[ FAIL 0 | WARN 0 | SKIP 1 | PASS 893 ]`.
- Wrong turn kept: the first version decided `unchanged` before reading back, so a strip that
  missed an XMP position (bytes unchanged) reported `unchanged`; the stand-in-strip test caught
  it, and the read-back now runs first.
- Next: Phase 5, docs, research and checks

## Phase 5, 2026-11-24

- Completed: roxygen and examples (run), `check_pkgdown()` clean, 0 lints (main has 0; the
  test setups moved into `helper-photos.R`); `research/boundary.md`, `research/exiftool.md`
  ("Writing"), `research/dependencies.md` (magick confirmed, in Suggests); NEWS, README,
  `CLAUDE.md`; public-text grep clean for this branch's files.
- Found: `data-raw/dependencies_tables.py` held crate's verdict at `>= 0.17.0` while the
  survey file said `>= 0.21.0` (#11's hand edit), so regenerating reverted it; the script now
  matches.
- Next: `/code-check branch`, then archive and PR
