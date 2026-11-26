## Outcome

#8 wrote the `sheet` family's first function, `flk_sheet_tile()`: one image per site from the
photos linked to it, in the views, order and columns the caller gives (`views`, `ncol`,
`by_row`), each photo turned upright and fitted into a `panel` box keeping its shape, centred on
a `background`. Views are checked by `flk_check_views()` itself, so a check and a sheet of the
same rows cannot disagree: a repeated view always stops a site, a missing one stops it unless
`blank = TRUE`, and a site no named view shows gets no image either way. Checks run in a fixed
order (views, then name, then name clash, then reading photos). The image carries none of the
photos' metadata, is staged, read back and placed through the `organise` helpers, and never
replaces a photo in `x`. The owner chose, at the gate, rows of flick's own (`sources`: the
checksum in each panel) over `photo_files` rows, since `photo_files` holds one `derived_from`,
and to ask crate how a file made from many photos is recorded: NewGraphEnvironment/crate#80.
Recorded in `research/boundary.md` (the `amalg_cv` row and the note above "Two jobs") and
`research/dependencies.md` (magick confirmed for placing photos in one image). fpr's
`fpr_photo_amalg_cv()` was read for the job: it forces every photo to `560x420!`, squashing a
portrait, and writes into the folder it read.

## Measurement

- magick 2.9.1: `image_append()` of panels keeps the first photo's EXIF; a JPEG tile with
  `site_a/IMG_0001.JPG` first read back with its time, position and camera. `image_strip()`
  removes them, and the test that the image holds no metadata fails without it.
- `image_trim(fuzz = 20)` measured a fixture landscape panel as 37, not 40, px wide, so panel
  shapes are read from exact PNG pixels. A first pixel test read every band as photo: magick's
  `as.integer()` of a bitmap reorders it to `[y, x, channel]` (wrong turn kept; `unclass()`
  first).
- The Plan review's two blockers both held: `site_b/not_an_image.jpg` is never linked (no media
  type), and `site_a/IMG_0002.JPG` is 4:3, the panel's shape, so it could not tell fitting from
  squashing. The shape test uses a square panel with a portrait and a 3:2 landscape, and fails
  four expectations when photos are forced to the panel's shape.
- Branch review: 3 rounds, 7 findings, all fixed; round 2's was inside round 1's fix (a
  precedence test whose unreadable photo sat on a view not asked for). Ended by enumeration: 21
  claims in the roxygen, 20 shown guarded by a single mutation each (`review-round3.md`), 1
  accepted (which of several paths holding the same bytes is read).
- On this Mac the file system folds an NFC and an NFD spelling of one accented name into one
  file; the earlier site's image stands and the later is `name_clash` (tested, skipped where the
  file system tells them apart).

Closed by: PR (to follow) for #8
