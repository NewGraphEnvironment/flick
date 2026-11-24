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
