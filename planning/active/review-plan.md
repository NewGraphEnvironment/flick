# Plan review of #7 (Plan agent, background, spawned 2026-11-24T23:56Z)

Returned after Phase 1 had landed (4f2db47); it reviewed the plan and `R/derive.R` as they then
stood. Each finding below carries the verdict reached by probing it, and what was done.

| # | Kind | Finding | Verdict | Action |
|---|---|---|---|---|
| 1 | Blocker | PNG output differs between runs (a `tIME` chunk), so a second run is `exists`, not `present` | Not reproduced: two PNG encodes of IMG_0001, IMG_0002 and photo.png, read from bytes, 1.5 s apart, are identical. The reviewer most likely read by path, which gives magick the file's dates | A test asserts a second PNG run is `present` |
| 2 | Blocker | A conversion loses the photo's metadata: HEIC to JPEG keeps no EXIF; PNG to PNG loses its eXIf (time), keeping only a PNG text Make | Confirmed (HEIC to JPEG: no DateTimeOriginal, GPS or Make) | The harness carries time, position and camera back with ExifTool (`-tagsfromfile`, Orientation excluded) when the read-back lacks what the row had; without ExifTool the copy is placed and `detail` says what was not carried. Tests per source format |
| 3 | Assumption | Verifying against the asked size fails a box, a photo not enlarged, and HEIC (the reader gives 64x64 for a 32x24 magick HEIC) | Box and not-enlarged: already handled, since `derive_verify()` compares with the dimensions computed for this photo, not the asked size. HEIC: confirmed, a reader defect in `flk_index_read()` (ExifTool's `ImageWidth` from the `ispe` box, not its clean aperture) | Size is verified from magick's reading of the bytes made, not the reader. The reader defect is filed as its own issue, not worked around |
| 4 | Assumption | flick's JPEG reader reads no XMP, so a "position" strip that leaves XMP GPS reads back clean | Accepted | `flk_derive_strip()` verifies with its own ExifTool read of every GPS group; test on a copy given XMP-only GPS |
| 5 | Assumption | A strip that changes nothing writes a duplicate of the original | Accepted | Such a row is `unchanged` and nothing is written; tested |
| 6 | Assumption | A PNG named `.jpg`: ExifTool refuses to write a PNG named `.jpg`, and the staged copy is named `<k>.img` | Accepted for ExifTool | The ExifTool staging file takes its extension from the media type |
| 7 | Assumption | `tempdir()` may be non-ASCII (a Windows profile) | Accepted for ExifTool only: magick is handed bytes | ExifTool calls refuse a non-ASCII staging path with a `failed` row that names it |
| 8 | Gap | Conversion clashes untested | Already in `test-derive.R` (`a.jpg` and `a.png` both made `a.jpg`) | None |
| 9 | Gap | HEIC orientation unexercised; HEIC tests need a magick built with HEIC | Accepted | HEIC tests skip without `magick_config()$heic`; the carried tags exclude Orientation |
| 10 | Gap | One ExifTool process per non-JPEG read-back | Accepted as a cost | Recorded in `research/exiftool.md`; batching left for when a caller needs it |
| 11 | Gap | `size` unspecified; `-all=` and Adobe APP14 on CMYK JPEG | `size` is checked in `derive_size()`. Adobe: to probe in Phase 4 | Phase 4 |
| 12 | Ordering | `R/exiftool_write.R` is needed before resize | Accepted (finding 2) | Moved into Phase 2 |
| 13 | Acceptance | The position test passes a `-gps:all=`-only strip; no-`to` should also show nothing written | Accepted | Tests added |
