# Findings — `flk_sheet_*`: one image made from many photos (#8)

## Issue context

**If we do it:** a report gets one image made from several photos of a site, with the views, their order and the layout given as arguments, and a missing view reported. **If we never do:** the tile image keeps six views and one layout written into the code, and a site with a missing photo gets an image with a gap that nothing mentions.

## Problem

flick's functions so far are the `index` (#4) and `check` (#5) families; #3 set the names and families. `fpr_photo_amalg_cv()` tiles six views of a site into one image. `research/boundary.md` records what it assumes: the six views, their order, the panel size and the output name are fixed; a missing view silently leaves a gap; a repeated view adds a panel; and the image is written into the folder it read from, so the next reading of that folder finds it.

## Proposed Solution

The `sheet` family, `flk_sheet_<detail>()`: one image from many photos.

- **Tile:** the photos of one site, in the order and layout the caller gives, written where the caller says. Views are an argument with no default list. A missing or repeated view stops the tile for that site and is returned as a row, unless the caller asks for a blank panel.
- The function returns one row per image written, with the checksums of the photos it was made from.

Tests, each on fixture files, that the old code fails:

- four views in a two-by-two layout;
- a site missing one view is reported, and no image is written for it;
- portrait and landscape photos in one tile keep their shapes.

## Waits on

- The `index` (#4) and `check` (#5) families: the rows it reads, and the check of views it relies on.
- The image verdict in `research/dependencies.md`, which this family confirms or replaces with a test on fixture files.

Relates to #3

## fpr_photo_amalg_cv(), read from the installed fpr (2026-11-26)

Selects files by regex `_upstream\.|_road\.|_inlet\.` and `_barrel\.|_outlet\.|_downstream\.`, orders each trio by a fixed `case_when`, scales every photo with `size = "560x420!"` (the `!` ignores the aspect ratio, so a portrait is squashed into a landscape panel), stacks each trio into a column and appends the two columns, then writes `<dir_photos><site_id>/crossing_all.JPG`: into the folder it read. A missing view gives a shorter column; a second file matching one view adds a panel.

## Fixture sizes (flk_index_read, stored frame)

- `site_a/IMG_0001.JPG` 32 x 24, orientation 6: upright 24 x 32, a portrait
- `site_a/IMG_0002.JPG` 24 x 18, landscape
- `site_b/no_exif.jpg` 20 x 10; `site_b/no_offset.jpg` 24 x 32; `site_b/site_1(2).v2.JPG` 16 x 16; `site_b/png_named.jpg` 12 x 8 (PNG bytes)
- `site_c/photo.png` 30 x 20; `site_c/photo.heic`
- unreadable: `site_b/empty.jpg`, `not_an_image.jpg`, `truncated.jpg`

## magick, measured 2026-11-26 (magick 2.9.1)

- `image_append()` of panels keeps the first image's EXIF: a JPEG tile with IMG_0001 first
  read back with its time, position and camera. `image_strip()` removes them. The test "the
  image holds none of the photos' metadata" fails without it.
- magick's `as.integer()` on a bitmap returns `[y, x, channel]`, not the `[channel, x, y]` of
  `image_data()`; the pixel helper unclasses first.
- `image_trim(fuzz = 20)` on the fixtures under-measured a landscape panel (37, not 40 px):
  the hue-shifted `rose:` fixtures have edges near any background. Shapes are read from exact
  PNG pixels instead.

## Pre-existing, seen in code-check round 1 (2026-11-26)

`flk_check_views()` spells a project as `text_native(as.character())`, so a numeric project of
100000 is "1e+05" in its rows (its `site` goes through `check_text()`, which writes it in full).
`flk_sheet_tile()` matches the check's spelling for the key and reports it in `project`, and
names the image from `check_text()` (`100000_site_a.jpg`). Not changed here: a check's row
shape is #5's.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| Shape test failed with bands "not background" | `as.integer()` of a magick bitmap reorders its dimensions; `unclass()` first |
