## Outcome

The `index` family exists. `flk_index_read()` lists photos and returns one row per file in
crate 0.17.0's `photo_files` table: path as given, SHA-256, size, the time taken with its
offset (and the UTC instant only when the offset is known), GPS signed by hemisphere, frame
size, media type from the bytes, camera, orientation, and a `problem` saying what could not
be read. `flk_index_link()` places photos at a site and view from the caller's rule, as
`photo_links` rows, and reports in classed warnings what it does not place or cannot link.
crate#67 merged during the plan gate, so the plan built against the two registered tables.
JPEG is read by flick in base R; exif was measured on the fixtures and not taken; other
formats go through ExifTool by way of exiftoolr. The review found its best defects at the
ExifTool boundary, one inside each earlier fix, including a file name that turned a read into
a write; what was learned there is `research/exiftool.md`. Decisions are in the plan and in
#4's body.

## Measurement

- exif 0.1.1 on the eight JPEG fixtures (`data-raw/exif_compare-fixtures.R`): no offset on any
  file; a missing position as 0, 0 on 2 of the 5 it read; EXIF pixel sizes (a resized copy
  read as 32 x 24, not 16 x 12; 0 x 0 on 4 of 5); the whole vector stopped at a valid JPEG
  with no EXIF. Times correct on all 5. Verdict moved from "use for JPEG (provisional)" to
  "not taken" (`research/dependencies.md`).
- Mutation checks: every guarded behaviour, restored, turns its test red (findings.md lists
  each and the failure count); 233 tests pass at the end, `devtools::check()` 0 errors, 0
  warnings.
- `/code-check branch` ran six rounds plus the plan review (seven reviewer agents, two over
  the bound; the sixth at the owner's request): 4, 3, 3, 5, 4 and 1 findings; rounds 3 to 6
  each found a defect inside an earlier fix, so the loop ended on an enumeration of every
  boundary a value crosses (findings.md, "Enumeration, final", with round 6's revision of the
  listing). Earlier enumerations were found incomplete by the next round; that is recorded
  rather than tidied.

## Evidence

- `data-raw/logs/fixtures_make/20261116_*` — ExifTool's read-back of every fixture
- `data-raw/logs/exif_compare/20261116_*` — exif against that read-back
- `review-plan.md`, `review-round*.md` in this directory

Closed by: the PR for branch `4-flk-index-read-photos-and-their-metadata`
